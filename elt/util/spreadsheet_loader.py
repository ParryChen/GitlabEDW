from os import environ as env
from time import time
from typing import Dict

import pandas as pd
from sqlalchemy import create_engine


def csv_loader(csv_path: str) -> pd.DataFrame:
    """
    Load in data from a csv file and return it in a DataFrame.
    """

    return pd.read_csv(csv_path)


def spreadsheet_loader(args: Dict[str, str], sheet_path = None) -> None:
    """
    Loads in a csv-style spreadsheet either locally or from google sheets and
    then uploads it to a database."
    """

    # Create a sqlalchemy engine from env vars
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

    engine = create_engine(conn_string)


    # Extract the schema and the table name from the file name
    schema, table = sheet_path.split('/')[-1].split('.')[0:2]
    sheet_df = csv_loader(sheet_path)

    # Upload to the database with an extra column stating the upload date
    sheet_df.columns = [column_name.replace(' ','_').replace('/','_')
                        for column_name in sheet_df.columns]
    sheet_df['uploaded_at'] = time()
    sheet_df.to_sql(name=table,con=engine,schema=schema,
                    if_exists='append', index=False)

    print('Successfully loaded {} rows into {}.{}'.format(sheet_df.shape[0],
                                                      schema, table))


if __name__ == "__main__":
    sheet_path = '/Users/thomaslapiana/Documents/historical.sales_quota.csv'
    spreadsheet_loader(env, sheet_path)
