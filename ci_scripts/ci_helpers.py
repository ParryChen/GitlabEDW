from functools import partial
from logging import info, exception
from os import environ as env
from subprocess import run, PIPE

from fire import Fire


def auth_gcloud(bash):
    '''
    Authenticate with Gcloud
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


def find_sql_instance(bash):
    '''
    if the commit ref name is master than just use the production instance name
    find the gcp instance with the same ref slug, don't worry about the ID
    '''
    if env['CI_COMMIT_REF_NAME'] == 'master':
        return env['GCP_PRODUCTION_INSTANCE_NAME']

    instance_list_raw = bash('gcloud sql instances list --project {}'.format(env['GCP_PROJECT']), stdout=PIPE).stdout
    instance_list = [instance_name
                     for instance_row
                     in instance_list_raw.decode("utf-8").split(' ')
                     for instance_name
                     in instance_row.split('\n')
                     if env['CI_COMMIT_REF_NAME'] in instance_name]
    print(instance_list)

def set_sql_instance():
    '''
    create a sql instance using the slug and ci_job_id
    '''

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
        'find_sql_instance': find_sql_instance(bash)
    })
