from atexit import register
from functools import partial
from logging import info, exception, basicConfig
from os import environ as env
from subprocess import run, PIPE, Popen, _active, _cleanup
import sys
from typing import Tuple

from fire import Fire


def exit_cleanup():
    '''
    Make sure that when the script exits it kills all subprocesses.
    '''

    for proc in _active:
        proc.kill()
        proc.communicate()
    _cleanup()
    info('Processes cleaned up.')
    print(_active)

def auth_gcloud(bash) -> None:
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


def find_sql_instance(gcp_instance_ref_slug) -> str:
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


def set_sql_instance() -> Tuple[str, str]:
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

def use_cloudsqlproxy(command: str=None) -> None:
    '''
    start the cloud proxy
    make sure it is available
    run the command
    stop the proxy
    '''

    # Get the instance name and start the proxy
    instance_name, _ = set_sql_instance()
    sql_proxy_command = 'cloud_sql_proxy -instances={}:{}:{}=tcp:5432 -credential_file=gcp_credentials.json -verbose=False'
    sql_proxy = Popen(sql_proxy_command.format(env['GCP_PROJECT'],
                                             env['GCP_REGION'],
                                             instance_name),
                      shell=True)

    # Make sure the proxy hasn't failed before running the command
    if sql_proxy.poll():
        exception('The proxy has failed.')
    info('Proxy is running.')
    try:
        run(command, shell=True, check=True)
    except:
        exception('Sub command failed.')
    sql_proxy.kill()
    info('Proxy has been killed.')
    return


def delete_review_cloudsql():
    '''
    delete the instance unless it is master
    '''


def refresh_dev_cloudsql():
    '''
    Update the dev instance once per day
    '''

if __name__ == '__main__':
    # Do some setup before running any Fire functions
    register(exit_cleanup)
    basicConfig(stream=sys.stdout, level=20)
    bash = partial(run, shell=True, check=True)
    auth_gcloud(bash)
    Fire({
        'use_proxy': use_cloudsqlproxy
    })
    info('Job complete.')
    sys.exit()
