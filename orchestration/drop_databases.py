#!/usr/bin/env python3

import logging
from os import environ as env
from typing import Dict, List

import pandas as pd
from sqlalchemy.engine import Engine

from common_utils import snowflake_engine_factory


def get_list_of_clones():
    """
    Get a list of all databases besides analytics and raw.
    This will delete clones for open MRs, so users may need to rerun the review job.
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
    Drop each of the databases for the clonses that exist.
    """

    logging.info('Creating list of clones...')
    databases = get_list_of_clones()
    logging.info('Prepping to drop...')

    for i in databases:
        drop_query = "DROP DATABASE {};".format(i)
        logging.info(drop_query)
        #pd.read_sql_query(drop_query, engine)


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
