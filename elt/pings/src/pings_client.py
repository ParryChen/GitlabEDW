import os
import yaml
import logging
import psycopg2
import psycopg2.sql

from configparser import ConfigParser
from datetime import datetime

from elt.schema import Schema, Column, schema_apply
from elt.job import Job, State

from utils.db import DB

class PingsClient:
    JOB_VERSION = 1
    DATE_MIN = datetime(2013, 1, 1)

    def __init__(self, days_to_run=None):
        # Days in the past the extractor will fetch
        if days_to_run and int(days_to_run) > 0:
            self.days_to_run = int(days_to_run)
        else:
            self.days_to_run = 10

        # Connection settings for each DB used
        self.db_env_parser = self.get_db_environment()

        # Tables to be extracted
        # List of {import_db:, import_query:, export_db:, export_schema:,
        #          export_table:, export_table_schema: Schema} dictionaries
        self.tables = []
        self.process_db_manifest()


    def get_db_environment(self):
        myDir = os.path.dirname(os.path.abspath(__file__))
        myPath = os.path.join(myDir, 'config', 'db_environment.conf')
        EnvParser = ConfigParser()
        EnvParser.read(myPath)
        return EnvParser


    def get_db_creds(self, db_name):
        return {
            'host': os.path.expandvars(self.db_env_parser.get(db_name, 'host')),
            'port': os.path.expandvars(self.db_env_parser.get(db_name, 'port')),
            'user': os.path.expandvars(self.db_env_parser.get(db_name, 'user')),
            'password': os.path.expandvars(self.db_env_parser.get(db_name, 'pass')),
            'database': os.path.expandvars(self.db_env_parser.get(db_name, 'database')),
        }


    def process_db_manifest(self):
        """
        Read the db_manifest.yaml and store all the info for the tables to be
        extracted in self.tables

        Info stored for each table:
           {import_db:, import_query:, export_db:, export_schema:,
            export_table:, export_table_schema: Schema}
        """
        myDir = os.path.dirname(os.path.abspath(__file__))
        db_manifest = os.path.join(myDir, 'config', 'db_manifest.yaml')

        with open(db_manifest, 'r') as f:
            yaml_str = f.read()
            raw = yaml.load(yaml_str)

            for table, table_data in raw.items():
                table_info = {}

                table_info['import_db'] = table_data['import_db']
                table_info['import_query'] = (table_data['import_query'].format(days=self.days_to_run)).strip()
                table_info['export_db'] = table_data['export_db']
                table_info['export_schema'] = table_data['export_schema']
                table_info['export_table'] = table_data['export_table']
                table_info['export_table_primary_key'] = table_data['export_table_primary_key'].strip()

                columns = []

                for column, data_type in table_data['export_table_schema'].items():
                    is_mapping_key = column == table_info['export_table_primary_key']

                    column = Column(table_schema=table_data['export_schema'],
                                    table_name=table_data['export_table'],
                                    column_name=column,
                                    data_type=data_type,
                                    is_nullable=not is_mapping_key,
                                    is_mapping_key=is_mapping_key)
                    columns.append(column)

                table_info['export_table_schema'] = Schema(table_data['export_schema'], columns)

                self.tables.append(table_info)


    def schema_apply(self):
        """
        Apply the schema for all the tables in self.tables to the EXPORT_DB
        """
        db_config = self.get_db_creds('EXPORT_DB')
        export_db = DB(db_config)

        with export_db.open() as db:
            schema_apply(db, Job.describe_schema())

            for table_info in self.tables:
                schema_apply(db, table_info['export_table_schema'])


    def prepare_db_connections(self):
        """
        Create one DB object for each import database we are going to read from
        """
        import_dbs = {}

        for table_info in self.tables:
            if table_info['import_db'] not in import_dbs:
                db_config = self.get_db_creds(table_info['import_db'])
                import_dbs[table_info['import_db']] = DB(db_config)

        return import_dbs


    def export(self):
        """
        Export the data for each table defined in self.tables and import them
        in EXPORT_DB
        """
        psycopg2.extras.register_default_json(loads=lambda x: x)

        import_dbs = self.prepare_db_connections()

        db_config = self.get_db_creds('EXPORT_DB')
        export_db = DB(db_config)

        for table_info in self.tables:
            logging.info("Exporting data for : {}".format(table_info['export_table']))

            mydb = import_dbs[table_info['import_db']]

            target_columns = PingsClient.target_columns(table_info['export_table_schema'])

            with mydb.open() as db, \
              db.cursor(cursor_factory=psycopg2.extras.DictCursor) as import_cursor:
                query = PingsClient.filter_query(
                            table_info['import_query'],
                            target_columns
                        )

                import_cursor.execute(query)

                logging.info('Records fetched: {}'.format(import_cursor.rowcount))

                insert_query = PingsClient.generate_insert_query(table_info, target_columns)

                insert_template = PingsClient.generate_template(table_info['export_table_schema'])

                with export_db.open() as dw, dw.cursor() as dw_cursor:
                    # result = import_cursor.fetchall()

                    # psycopg2.extras.execute_values (
                    #     dw_cursor, insert_query, result,
                    #     template='({})'.format(insert_template),
                    #     page_size=1000
                    # )

                    result = import_cursor.fetchmany(1000)

                    while result:
                        psycopg2.extras.execute_values (
                            dw_cursor, insert_query, result,
                            template='({})'.format(insert_template),
                            page_size=1000
                        )

                        result = import_cursor.fetchmany(1000)


    def generate_template(schema):
        """
        Helper method that given a target schema generates the attributes as a
        comma seperated string
        """
        return ','.join(map(str, ['%({})s'.format(v.column_name) for v in schema.columns.values()]))


    def target_columns(schema):
        """
        Helper method that given a target schema generates the attributes as a
        comma seperated string
        """
        return ','.join(map(str, [v.column_name for v in schema.columns.values()]))


    def filter_query(query, filtered_columns):
        """
        Helper method that given an SQL query as string and a target schema
        extends the query tp select only the attributes from the target schema
        """
        return psycopg2.sql.SQL(
            'SELECT {filtered_columns} FROM ({import_query}) as tmp'.format(
                filtered_columns=filtered_columns,
                import_query=query
            )
        )


    def generate_insert_query(table_info, columns):
        """
        Helper method that given a table_info entry generates the base INSERT SQL
        """
        return 'INSERT INTO {export_schema}.{export_table} ({columns}) values %s ON CONFLICT ({pkey}) DO NOTHING'.format(
                    export_schema=table_info['export_schema'],
                    export_table=table_info['export_table'],
                    columns=columns,
                    pkey=table_info['export_table_primary_key'],
               )
