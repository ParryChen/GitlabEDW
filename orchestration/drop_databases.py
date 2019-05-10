#!/usr/bin/env python3

import logging
from os import environ as env

import pandas as pd
from snowflake.sqlalchemy import URL
from sqlalchemy import create_engine
from sqlalchemy.engine import Engine
from typing import Dict, List

def engine_factory(config_dict: Dict) -> Engine:
    """
    Generate a snowflake engine based on a dict.
    """

    engine = create_engine(URL(
        account = config_dict['SNOWFLAKE_ACCOUNT'],
        user = config_dict['SNOWFLAKE_TRANSFORM_USER'],
        password = config_dict['SNOWFLAKE_PASSWORD'],
        database = config_dict['SNOWFLAKE_TRANSFORM_DATABASE'],
        schema = 'INFORMATION_SCHEMA',
        warehouse = config_dict['SNOWFLAKE_TRANSFORM_WAREHOUSE'],
        role = config_dict['SNOWFLAKE_TRANSFORM_ROLE'],
        timezone = config_dict['SNOWFLAKE_TIMEZONE'],
    ))
    return engine

def get_list_of_clones():
    """
    description
    """
    query = """
    SELECT DATABASE_NAME as database_name
    FROM INFORMATION_SCHEMA.DATABASES
    WHERE DATABASE_NAME NOT IN ('ANALYTICS', 'RAW')
    """

    databases_df = pd.read_sql_query(query, engine)
    databases = list(databases_df['database_name'])
    return(databases)

def main(engine: Engine):
    """
    description
    """
    logging.info('Creating list of clones...')
    databases = get_list_of_clones()
    logging.info('Prepping to drop...')

    for i in databases:
        drop_query = "DROP DATABASE {};".format(i)
        pd.read_sql_query(query, engine)

if __name__ == '__main__':
    logging.basicConfig(level=20)
    logging.info('Starting script...')
    config_dict = env.copy()

    logging.info('Creating engine...')
    engine = engine_factory(config_dict)
    logging.info(f'Engine Created: {engine}')

    logging.info('Prepping to drop databases...')
    main(engine)
    logging.info('Clones dropped successfully.')
