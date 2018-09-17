#!/usr/bin/env python
from os import environ as env

from snowflake.sqlalchemy import URL
from sqlalchemy import create_engine

# Query to be executed
query = """copy into raw.snowplow.events (jsontext)
                from @raw.snowplow.events
                file_format=(type='JSON'),
                on_error='skip_file';"""

engine = create_engine(
            URL(
                user=env['SF_USER'],
                password=env['SF_PASSWORD'],
                account=env['SF_ACCOUNT'],
                role='LOADER',
                warehouse='LOADING'
))

# Test the connection and print the version
try:
    connection = engine.connect()
    results = connection.execute('select current_version()').fetchone()
    print(results[0])
finally:
    connection.close()
    engine.dispose()

# Execute the query
try:
    connection = engine.connect()
    connection.execute(query)
finally:
    connection.close()
    engine.dispose()

