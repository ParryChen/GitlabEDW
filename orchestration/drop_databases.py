#!/usr/bin/env python3

import logging
from os import environ as env
from typing import Dict, List

import pandas as pd
from sqlalchemy.engine import Engine

from common_utils import snowflake_engine_factory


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
    engine = snowflake_engine_factory(config_dict)
    logging.info(f'Engine Created: {engine}')

    logging.info('Prepping to drop databases...')
    main(engine)
    logging.info('Clones dropped successfully.')
