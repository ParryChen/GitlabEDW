import logging
import os
import sys
import yaml
from typing import Dict, List

import pandas as pd
from fire import Fire
from sqlalchemy import create_engine
from sqlalchemy.engine import Engine


def manifest_reader(file_path: str) -> Dict[str, str]:
    """
    Read a manifest file into a dictionary and pass it back.
    """

    with open(file_path, 'r') as file:
        manifest_dict = yaml.load(file)

    return manifest_dict


def query_results_generator(query: str, engine: Engine) -> pd.DataFrame:
    """
    Use pandas to run a sql query and load it into a dataframe.
    Yield it back in chunks for scalability.
    """

    query_df_iterator = pd.read_sql(
            sql=query,
            con=engine,
            chunksize=10000,
    )

    yield query_df_iterator


def engine_factory(connection_dict: Dict[str, str], env: Dict[str, str]) -> Engine:
    """
    Create a postgres engine to be used by pandas.
    """

    # Set the Vars
    user = env[connection_dict['user']]
    password = env[connection_dict['pass']]
    host = env[connection_dict['host']]
    database = env[connection_dict['database']]
    port = env[connection_dict['port']]

    # Inject the values to create the engine
    engine = create_engine(f"postgresql://{user}:{password}@{host}:{port}/{database}")
    return engine


def main(*file_paths: List[str]) -> None:
    """
    Read data from a postgres DB and write it to stdout following the
    Singer spec.
    """

    # Get the env vars
    env = os.environ.copy()

    # Iterate through the manifests
    for file_path in file_paths:
        logging.info(f"Reading manifest at location: {file_path}")
        manifest_dict = manifest_reader(file_path)

        logging.info("Creating database engine...")
        connection_dict = manifest_dict['connection_info']
        engine = engine_factory(connection_dict, env)

        for table in manifest_dict["tables"]:
            logging.info(f"Querying for table: {table}")

            # Format the query
            raw_query = manifest_dict["tables"][table]["import_query"]
            query = raw_query.format(**env)

            results_chunker = query_results_generator(
                    query=query,
                    engine=engine,
            )

            for chunk_df in results_chunker:
                logging.info('loaded a chunk...')


if  __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    Fire({
        'tap': main,
    })
