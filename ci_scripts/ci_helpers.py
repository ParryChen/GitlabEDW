from functools import partial
from logging import info, exception
from os import environ as env
from subprocess import run, PIPE

from fire import Fire


def auth_gcloud(bash):
    '''
    Authenticate the gcloud service account
    '''

    try:
        with open('gcp_credentials.json', 'w') as file:
            file.write(env['GCP_SERVICE_CREDS'])
    except:
        exception('Could not store GCP creds as a json file.')
        raise

    try:
        bash('gcloud auth activate-service-account --key-file=gcp_credentials.json')
    except:
        exception('Could not authenticate service account.')

    info('Account successfully authenticated.')


def find_sql_instance(gcp_instance_ref_slug):
    '''
    find the gcp instance with the same ref slug, don't worry about the ID
    '''
    if env['CI_COMMIT_REF_NAME'] == 'master':
        return env['GCP_PRODUCTION_INSTANCE_NAME']

    instance_list_raw = run('gcloud sql instances list --project {}'.format(env['GCP_PROJECT']),
                            stdout=PIPE,
                            shell=True,
                            check=True).stdout
    try:
        [instance_name] = [instance_name
                           for instance_row
                           in instance_list_raw.decode("utf-8").split(' ')
                           for instance_name
                           in instance_row.split('\n')
                           if gcp_instance_ref_slug in instance_name]
    except:
        exception('No instance found.')
    return instance_name


def set_sql_instance():
    '''
    Create a sql instance using the slug and ci_job_id.

    Max length for instance name is 95, take away the length of the
    job_id and the two hyphens and that leaves 83 characters for the name.
    '''

    slug_length = 83 - len(env['CI_PROJECT_NAME'])
    gcp_instance_ref_slug = '{}-{}'.format(env['CI_PROJECT_NAME'],
                                       env['CI_COMMIT_REF_SLUG'][0:slug_length])
    job_gcp_instance_name = '{}-{}'.format(gcp_instance_ref_slug,
                                           env['CI_JOB_ID'])

    instance_name = find_sql_instance(gcp_instance_ref_slug)
    info('Found instance with name: {}'.format(instance_name))
    return instance_name, job_gcp_instance_name

def delete_review_cloudsql():
    '''
    delete the instance unless it is master
    '''

def setup_cloudsqlproxy():
    '''
    start the cloud proxy
    make sure it is available
    run the command
    stop the proxy
    '''

def refresh_dev_cloudsql():
    '''
    Update the dev instance once per day
    '''

if __name__ == '__main__':
    bash = partial(run, shell=True, check=True)
    auth_gcloud(bash)
    Fire({
        'set_sql_instance': set_sql_instance
    })
