WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.subscriptions
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)         as subscription_id,
      CAST(user_id as integer)         as user_id,
      CAST(subscribable_id as integer)         as subscribable_id,
      CAST(project_id as integer)         as project_id,
      subscribable_type,
      CAST(subscribed as boolean)         as subscribed,
      CAST(created_at as timestamp)         as created_at,
      CAST(updated_at as timestamp)         as updated_at

    FROM source


)

SELECT *
FROM renamed