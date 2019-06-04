import json
import logging
from os import environ as env
import sys

from api import BambooAPI

from common_utils import snowflake_engine_factory

if __name__ == '__main__':
    """Generate an employees.yml file from BambooHR data."""

    logging.basicConfig(stream=sys.stdout, level=20)

    bamboo = BambooAPI(subdomain='gitlab')

    config_dict = env.copy()
    snowflake_engine = snowflake_engine_factory(config_dict, "LOADER")

    # tabular_data = {
    #     'compensation': 'compensation',
    #     'jobinfo': 'jobInfo',
    #     'employmentstatus': 'employmentStatus'
    # }
    #
    # logging.info('Getting latest employee directory.')
    #
    # employees = bamboo.get_employee_directory()


    # with open('data.json', 'w') as outfile:
    #     json.dump(employees, outfile)

    put_query = "PUT file://data.json @raw.bamboohr.bamboohr_load AUTO_COMPRESS=TRUE;"

    try:
        connection = snowflake_engine.connect()
        results = connection.execute(put_query)
        logging.info(results)
    finally:
        connection.close()
        snowflake_engine.dispose()


    copy_query = """copy into raw.bamboohr.directory (jsontext)
                    from @raw.bamboohr.bamboohr_load
                    file_format=(type='JSON'),
                    on_error='skip_file';"""


    try:
        connection = snowflake_engine.connect()
        results = connection.execute(copy_query)
        logging.info(results)
    finally:
        connection.close()
        snowflake_engine.dispose()