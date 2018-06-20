import os
import yaml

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
        myDir = os.path.dirname(os.path.abspath(__file__))
        db_manifest = os.path.join(myDir, 'config', 'db_manifest.yaml')

        with open(db_manifest, 'r') as f:
            yaml_str = f.read()
            raw = yaml.load(yaml_str)

            for table, table_data in raw.items():
                table_info = {}

                table_info['import_db'] = table_data['import_db']
                table_info['import_query'] = table_data['import_query'].format(days=self.days_to_run)
                table_info['export_db'] = table_data['export_db']
                table_info['export_schema'] = table_data['export_schema']
                table_info['export_table'] = table_data['export_table']

                columns = []

                for column, data_type in table_data['export_table_schema'].items():
                    if column.endswith("_mapping_key"):
                        continue

                    # HACK: we should reformat this manifest file
                    mapping_key = "{}_{}_mapping_key".format(table, column)
                    is_mapping_key = mapping_key in table_data['export_table_schema']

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
        db_config = self.get_db_creds('EXPORT_DB')
        export_db = DB(db_config)

        with export_db.open() as db:
            schema_apply(db, Job.describe_schema())

            for table_info in self.tables:
                schema_apply(db, table_info['export_table_schema'])


    def export(self):
        for table_info in self.tables:
            print('---')
            print('')
            print('import_db: {}'.format(table_info['import_db']))
            print('import_query: {}'.format(table_info['import_query']))
            print('export_db: {}'.format(table_info['export_db']))
            print('export_schema: {}'.format(table_info['export_schema']))
            print('export_table: {}'.format(table_info['export_table']))
