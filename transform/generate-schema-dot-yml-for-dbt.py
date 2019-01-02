from os import environ as env
import pandas as pd
from sqlalchemy import create_engine
from snowflake.sqlalchemy import URL


fenv = env.copy()

engine = create_engine(URL(
    account = fenv['sf_account'],
    user = fenv['sf_user'],
    password = fenv['sf_password'],
    database = fenv['sf_database'],
    schema = fenv['sf_schema'],
    warehouse = fenv['sf_warehouse'],
    role = fenv['sf_role'],
    timezone = fenv['sf_timezone'],
))


table_names_df = pd.read_sql_query("""
SELECT table_name
FROM TABLES
WHERE lower(table_schema) = 'analytics'
""", engine)

table_names = list(table_names_df['table_name'])

f = open("schema.yml", "w")
f.write("version: 2 \n \n")
f.write("models:")

for table_name in table_names:
    f.write("  - name: "+ table_name.lower() +":\n") 
    f.write("    description:\n\n")
    f.write("      columns:\n")
    column_query = """
    SELECT lower(column_name) as column_name
    FROM COLUMNS
    WHERE table_name = '{}'
    AND lower(TABLE_SCHEMA) = 'analytics'
    ORDER BY ORDINAL_POSITION
    """.format(table_name)
    column_names_df = pd.read_sql_query(column_query, engine)
    column_names = list(column_names_df['column_name'])
    for column_name in column_names[:-1]: 
        f.write("        - name: " + column_name + "\n")
        f.write("          description: \"\" \n")
    else: 
        f.write("        - name: " + column_names[-1] + "\n")
        f.write("          description: \n \n")

f.close()
