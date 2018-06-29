from os import environ as env
from time import time
from typing import Dict, List

from fire import Fire
import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.engine.base import Engine


def engine_factory(args: Dict[str, str]) -> Engine:
    """
    Create a database engine from a dictionary of database info.
    """

    db_address = args['DB_CONN_ADDRESS']
    db_database = args['DB_CONN_DATABASE']
    db_port = args['DB_CONN_PORT']
    db_username = args['DB_CONN_USERNAME']
    db_password = args['DB_CONN_PASSWORD']

    conn_string = 'postgresql://{}:{}@{}:{}/{}'.format(db_username,
                                                       db_password,
                                                       db_address,
                                                       db_port,
                                                       db_database)

    return create_engine(conn_string)


def csv_loader(*paths: List[str], conn_dict: Dict[str,str] = None)  -> None:
    """
    Load in data from a csv file and return it in a DataFrame.

    Loader expects the naming convention of the file to be:
    <schema>.<table>.csv

    Column names can not contain parentheses. Spaces and slashes will be
    replaced with underscores.

    Paths can be a list that is separated by commas. No spaces. i.e.:
    python spreadsheet_loader.py csv <path_1> <path_2> <path_3> ...
    """

    engine = engine_factory(conn_dict or env)
    # Extract the schema and the table name from the file name
    for path in paths:
        schema, table = path.split('/')[-1].split('.')[0:2]
        try:
            sheet_df =  pd.read_csv(path)
        except FileNotFoundError:
            print('File {} not found.'.format(path))
            continue

        # Upload to the database with an extra column stating the upload date
        sheet_df.columns = [column_name.replace(' ','_').replace('/','_')
                            for column_name in sheet_df.columns]
        sheet_df['uploaded_at'] = time()
        sheet_df.to_sql(name=table,con=engine,schema=schema,
                        if_exists='append', index=False)

        print('Successfully loaded {} rows into {}.{}'.format(sheet_df.shape[0],
                                                          schema, table))




if __name__ == "__main__":
    Fire({
        'csv': csv_loader
    })
