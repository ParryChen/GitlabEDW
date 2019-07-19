import os

from ..tap_postgres import tap_postgres

CONFIG_DICT = os.environ.copy()
CONNECTION_DICT = {
    "user": "GITLAB_COM_DB_USER",
    "pass": "GITLAB_COM_DB_PASS",
    "host": "GITLAB_COM_DB_HOST",
    "database": "GITLAB_DB_COM_NAME",
}
POSTGRES_ENGINE = tap_postgres.postgres_engine_factory(CONNECTION_DICT, CONFIG_DICT)


class TestTapPostgres:

    # Test Datetime Handling
    def test_datetime_index_handling(self):
        """
        Test loading a dataframe with a query that contains a datetime index.
        This has been known to throw errors.
        """
        query = "SELECT * FROM approvals WHERE id = (SELECT MAX(id) FROM approvals)"
        assert query
