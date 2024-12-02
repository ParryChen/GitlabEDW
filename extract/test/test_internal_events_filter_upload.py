"""
Test internal_events_filter_upload
"""
from os import environ

import pandas as pd
import pytest
from extract.saas_usage_ping.internal_events_filter_upload import (
    InternalEventsFilterUpload,
)


@pytest.fixture(name="internal_events_filter_upload")
def get_internal_events_filter_upload():
    """
    Fixture with default class
    """
    environ["SNOWFLAKE_PROD_DATABASE"] = "PROD"
    return InternalEventsFilterUpload()


def test_get_metrics(internal_events_filter_upload):
    """
    Test get_metrics function
    1. Mock the API response
    2. Call get_metrics function
    3. Verify the returned metrics are correctly parsed and filtered
    """
    # Arrange
    mock_response = """
    - name: test_metric
      events:
        - name: test_event
          filter:
            key: value
    """
    internal_events_filter_upload.util.get_response = lambda url: type(
        "MockResponse", (), {"text": mock_response}
    )()
    internal_events_filter_upload.internal_events.filter_metrics = (
        lambda metrics: metrics
    )

    # Act
    result = internal_events_filter_upload.get_metrics()

    # Assert
    assert isinstance(result, list), "Result should be a list"
    assert len(result) == 1, "Result should contain one metric"
    assert result[0]["name"] == "test_metric", "Metric name should match"
    assert result[0]["events"][0]["name"] == "test_event", "Event name should match"
    assert result[0]["events"][0]["filter"] == {
        "key": "value"
    }, "Event filter should match"


def test_extract_filter_keys(internal_events_filter_upload):
    """
    Test extract_filter_keys function
    1. Test with multiple filters in events
    2. Test with single filter in events
    3. Test with no filter in events
    4. Verify all filter key-value pairs are extracted correctly
    """
    # Arrange
    test_metrics = [
        {"events": [{"filter": {"key1": "value1", "key2": "value2"}}]},
        {"events": [{"filter": {"key3": "value3"}}]},
        {"events": [{}]},  # Case with no filter
    ]
    expected_result = {("key1", "value1"), ("key2", "value2"), ("key3", "value3")}

    # Act
    result = internal_events_filter_upload.extract_filter_keys(test_metrics)

    # Assert
    assert (
        set(result) == expected_result
    ), "Extracted filter keys do not match expected values"


def test_list_to_dataframe(internal_events_filter_upload):
    """
    Test list_to_dataframe function
    1. Create test data
    2. Call list_to_dataframe function
    3. Check if the result is a pandas DataFrame
    4. Check if the column names and data match the expected values
    """
    test_data = [("key1", "value1"), ("key2", "value2")]
    expected_data = [["key1", "value1"], ["key2", "value2"]]
    expected_columns = ["PROPERTY_NAME", "FILTER_NAME"]

    # Act
    result_df = internal_events_filter_upload.list_to_dataframe(test_data)

    # Assert
    assert isinstance(result_df, pd.DataFrame), "Result should be a pandas DataFrame"
    assert result_df.columns.tolist() == expected_columns, "Column names do not match"
    assert result_df.values.tolist() == expected_data, "DataFrame values do not match"
