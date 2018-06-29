function auth_gcloud() {
  if [ ${GCP_AUTH:=1} = 0 ]; then
    # already authenticated
    return $GCP_AUTH
  fi

  if [ -n "$GCP_SERVICE_CREDS" ]; then
    echo $GCP_SERVICE_CREDS > gcp_credentials.json
    gcloud auth activate-service-account --key-file=gcp_credentials.json
    export GCP_AUTH=0
  else
    echo "No credentials provided."
    export GCP_AUTH=1
  fi

  return $GCP_AUTH
}

function find_sql_instance() {
  if [ "$CI_COMMIT_REF_NAME" = "master" ]; then
    export GCP_INSTANCE_NAME=$GCP_PRODUCTION_INSTANCE_NAME
    return 0
  fi

  if auth_gcloud; then
    INSTANCE=$(gcloud sql instances list --project "$GCP_PROJECT" | \
               grep "$GCP_INSTANCE_REF_SLUG" | \
               tail -n1 | \
               cut -d' ' -f1)
    INSTANCE_EXISTS=${PIPESTATUS[1]}

    if $INSTANCE_EXISTS && [ -n "$INSTANCE" ]; then
      export GCP_INSTANCE_NAME="$INSTANCE"
      return 0
    fi

    return 1
  fi
}

function set_sql_instance_name() {
  if auth_gcloud; then
    # 95 (max) - 10 (job_id) - 2 (`-`) = 83
    SLUG_LENGTH=$(( 83 - ${#CI_PROJECT_NAME} ))
    export GCP_INSTANCE_REF_SLUG=$CI_PROJECT_NAME-${CI_COMMIT_REF_SLUG:0:$SLUG_LENGTH}
    export JOB_GCP_INSTANCE_NAME=$GCP_INSTANCE_REF_SLUG-${CI_JOB_ID:0:10}

    if find_sql_instance; then
      echo "Found instance with name: $GCP_INSTANCE_NAME"
    fi
  fi
}

function gcloud_wait() {
  OPERATION_ID=$(gcloud $* | \
                grep "^name: " | \
                cut -d' ' -f2) # name: <operation_id>

  if [ -n "$OPERATION_ID" ]; then
      echo "Waiting for operation $OPERATION_ID."
      gcloud beta $1 operations wait "$OPERATION_ID"
  else
    echo "Cannot fetch OPERATION_ID, make sure to pass the `--async` option to gcloud."
    return 1
  fi

  return 0
}

function manage_review_cloudsql() {
  # Check to see if branch name equals the production EDW instance name
  if [ "$GCP_INSTANCE_NAME" = "$GCP_PRODUCTION_INSTANCE_NAME" ]; then
    echo "The branch name cannot match the production EDW instance name."
    return 1
  fi

  if auth_gcloud; then
    if [ -n "$GCP_INSTANCE_NAME" ]; then # instance exists
      if [ "$FORCE" = "true" ]; then
        # delete the old instances
        echo "Cleaning up old Cloud SQL instances for this branch."
        IFS=$'\n'
        for instance in $(gcloud sql instances list --project "$GCP_PROJECT" --filter "$GCP_INSTANCE_REF_SLUG" | tail -n +2 | cut -d' ' -f1); do
          echo "Deleting instance $instance."
          gcloud sql instances delete --async --quiet --project "$GCP_PROJECT" "$instance"
        done
      else
        echo "Instance is available at $GCP_INSTANCE_NAME"
        return 0
      fi
    fi

    export GCP_INSTANCE_NAME=$JOB_GCP_INSTANCE_NAME

    # Clone new instance and wait for it
    echo "Cloning new instance $GCP_INSTANCE_NAME."
    gcloud_wait sql instances clone --async --project "$GCP_PROJECT" "$GCP_PRODUCTION_INSTANCE_NAME" "$JOB_GCP_INSTANCE_NAME"
  fi

  return 0
}

function delete_review_cloudsql() {
  # Check to see if branch name equals the production EDW instance name
  if [ "$GCP_INSTANCE_NAME" = "$GCP_PRODUCTION_INSTANCE_NAME" ]; then
    echo "The branch name cannot match the production EDW instance name."
    return 1
  fi

  if auth_gcloud; then
    gcloud sql instances delete --async --project "$GCP_PROJECT" "$GCP_INSTANCE_NAME"
  fi
}

function setup_cloudsqlproxy() {
  INSTANCE_NAME=${1:-$GCP_INSTANCE_NAME}
  if auth_gcloud; then
    cloud_sql_proxy -instances="$GCP_PROJECT:$GCP_REGION:$INSTANCE_NAME"=tcp:5432 -credential_file=gcp_credentials.json -verbose=False &
  fi
}

function using_proxy() {
  ci_scripts/wait-for-it.sh localhost:5432 -q -s --timeout=60 -- $*
}

function stop_cloudsqlproxy() {
  kill -9 $(pgrep cloud_sql_proxy)
}

function refresh_dev_cloudsql() {
  # Get current UTC time
  H=$(date -u +%H)

  # Checks if between 4 and 7 AM UTC (11PM-2AM CST)
  # Prod backups happen between 8-12 AM UTC (3-7 AM CST)
  # 10#$H returns the hour in base 10
  if [ "$FORCE" = "true" ] || (( 4 <= 10#$H && 10#$H < 7 )); then
    if auth_gcloud; then
      echo "Restoring dev instance from latest successful prod backup."
      gcloud config set project "$GCP_PROJECT"
      gcloud sql backups list --instance "$GCP_INSTANCE_NAME" | grep SUCCESSFUL | head -n 1 | cut -d' ' -f1 | xargs -I % gcloud sql backups restore % --restore-instance="$GCP_DEV_INSTANCE_NAME" --backup-instance="$GCP_INSTANCE_NAME"
    fi
  else
      echo "Dev instance refresh not run: Only run between the hours of 4 AM UTC and 7 AM UTC"
  fi
}
