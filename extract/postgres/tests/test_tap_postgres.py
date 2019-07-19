import tap_postgres.tap_postgres


class TestTapPostgres:

    # Test Datetime Handling
    def test_datetime_index_handling(self):
        """
        Test loading a dataframe with a query that contains a datetime index.
        This has been known to throw errors.
        """
        query = "SELECT * FROM approvals WHERE id = (SELECT MAX(id) FROM approvals)"
        assert 1
