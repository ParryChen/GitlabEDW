import os

from gitlabdata.orchestration_utils import snowflake_engine_factory
import pandas as pd

from ..tap_postgres import tap_postgres


# Set up some fixtures
CONFIG_DICT = os.environ.copy()
CONNECTION_DICT = {
    "user": "GITLAB_COM_DB_USER",
    "pass": "GITLAB_COM_DB_PASS",
    "host": "GITLAB_COM_DB_HOST",
    "database": "GITLAB_COM_DB_NAME",
    "port": "PG_PORT",
}
POSTGRES_ENGINE = tap_postgres.postgres_engine_factory(CONNECTION_DICT, CONFIG_DICT)
SNOWFLAKE_ENGINE = snowflake_engine_factory(CONFIG_DICT, "SYSADMIN", "TEST")
TEST_TABLE = "tap_postgres_test_table"


def table_cleanup():
    """
    Cleanup the test table that is reused during testing.
    """
    try:
        connection = SNOWFLAKE_ENGINE.connect()
        connection.execute(f"DROP TABLE IF EXISTS {TEST_TABLE}")
    finally:
        connection.close()
        SNOWFLAKE_ENGINE.dispose()


class TestTapPostgres:
    def test_query_results_generator(self):
        """
        Test loading a dataframe by querying a known table.
        Confirm this doesn't throw errors.
        """
        query = "SELECT * FROM approvals WHERE id = (SELECT MAX(id) FROM approvals)"
        query_results = tap_postgres.query_results_generator(query, POSTGRES_ENGINE)
        assert query_results

    def test_dataframe_uploader1(self):
        """
        Attempt to upload a dataframe that includes a datetime index from postgres.
        """
        table_cleanup()
        query = "SELECT * FROM approver_groups WHERE id = (SELECT MAX(id) FROM approver_groups)"
        query_results = tap_postgres.query_results_generator(query, POSTGRES_ENGINE)
        for result in query_results:
            tap_postgres.dataframe_uploader(result, SNOWFLAKE_ENGINE, TEST_TABLE)
        uploaded_rows = pd.read_sql(f"select * from {TEST_TABLE}", SNOWFLAKE_ENGINE)
        assert uploaded_rows.shape[0] == 1

    def test_dataframe_uploader2(self):
        """
        Attempt to upload a dataframe that includes a datetime index from postgres.
        """
        table_cleanup()
        query = "SELECT * FROM merge_requests WHERE id = (SELECT MAX(id) FROM merge_requests)"
        query_results = tap_postgres.query_results_generator(query, POSTGRES_ENGINE)
        for result in query_results:
            tap_postgres.dataframe_uploader(result, SNOWFLAKE_ENGINE, TEST_TABLE)
        uploaded_rows = pd.read_sql(f"select * from {TEST_TABLE}", SNOWFLAKE_ENGINE)
        assert uploaded_rows.shape[0] == 1

    def test_load_incremental1(self):
        """
        Test to make sure that the incremental loader is catching all of the rows.
        """
        table_cleanup()
        test_table = "merge_requests"
        # Set some env_vars for this run
        execution_date = "2019-07-08 04:00:00+00:00"
        postgres_execution_date = "2019-07-08 04:00:00 +00:00"
        hours = "1"
        new_env_vars = {"EXECUTION_DATE": execution_date, "HOURS": hours}
        os.environ.update(new_env_vars)

        file_path = "analytics/extract/postgres/manifests/gitlab_com_db_manifest.yaml"
        manifest_dict = tap_postgres.manifest_reader(file_path)
        table_dict = manifest_dict["tables"]["merge_requests"]

        tap_postgres.load_incremental(
            table_dict["import_query"],
            POSTGRES_ENGINE,
            SNOWFLAKE_ENGINE,
            test_table,
            TEST_TABLE,
        )

        source_count_query = f"SELECT COUNT(*) FROM {test_table} WHERE updated_at BETWEEN '{postgres_execution_date}' - interval 'hours {hours}' AND '{postgres_execution_date}'"
        source_count_results = pd.read_sql(source_count_query, POSTGRES_ENGINE)

        target_count_query = f"SELECT COUNT(*) FROM {TEST_TABLE}"
        target_count_results = pd.read_sql(target_count_query, SNOWFLAKE_ENGINE)
        # use a formatted query from tap_postgres to get the records for that time period
        # upload them
        # confirm the same number of records exist in snowflake as was confirmed to be in postgres
        assert source_count_results == target_count_results
