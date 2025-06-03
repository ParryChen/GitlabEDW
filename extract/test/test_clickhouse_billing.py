"""
Test file for ClickHouse Billing extraction module
"""
import datetime
from unittest.mock import Mock, mock_open, patch

import pytest

from extract.clickhouse_billing.src.execute import (
    construct_url,
    extract_endpoint_data,
    get_formatted_dates,
    get_formatted_params,
    get_usage_cost,
    load_endpoints,
    process_endpoint_results,
    upload_data_to_snowflake,
    upload_to_snowflake,
)


@pytest.fixture(name="mock_config")
def get_mock_config():
    """Mock configuration object."""
    config = Mock()
    config.base_url = "https://api.clickhouse.cloud/v1/"
    config.encoding = "utf-8"
    config.schema_name = "CLICKHOUSE_BILLING"
    config.backfill_hours = 24
    config.overlapping_hours = 2
    config.snowflake_stage = "CLICKHOUSE_BILLING_STAGE"
    config.snowflake_role = "CLICKHOUSE_BILLING_ROLE"
    config.endpoints = [
        {
            "name": "usage_cost",
            "api_url": "organizations/",
            "params": "%s/usageCost?from_date=%s&to_date=%s",
            "table_name": "USAGE_COST",
        }
    ]
    config.environment_data = {
        "DEV": {"organization_id": "9b422269-5412-44e3-b628-3a1aaf6ff477"},
        "PROD": {"organization_id": "6810ca8d-8564-4cc6-893a-8c4a340fba7e"},
    }
    return config


@pytest.fixture(name="mock_json_utils")
def get_mock_json_utils():
    """Mock JsonUtils object."""
    json_utils = Mock()
    json_utils.get_response_as_dict.return_value = [{"cost": 100, "date": "2024-01-01"}]
    json_utils.enrich_json.return_value = [
        {"cost": 100, "date": "2024-01-01", "environment_name": "DEV"}
    ]
    return json_utils


@pytest.fixture(name="sample_dates")
def get_sample_dates():
    """Sample date objects for testing."""
    return {
        "start": datetime.datetime(2024, 1, 1, 10, 0, 0),
        "end": datetime.datetime(2024, 1, 2, 10, 0, 0),
    }


@pytest.fixture(name="sample_endpoint")
def get_sample_endpoint():
    """Sample endpoint configuration."""
    return {
        "name": "usage_cost",
        "api_url": "organizations/",
        "params": "%s/usageCost?from_date=%s&to_date=%s",
        "table_name": "USAGE_COST",
    }


@pytest.fixture(name="sample_results")
def get_sample_results():
    """Sample API results."""
    return [
        {"cost": 100.50, "date": "2024-01-01", "service": "compute"},
        {"cost": 75.25, "date": "2024-01-02", "service": "storage"},
    ]


@pytest.fixture(name="mock_config_dict")
def get_mock_config_dict():
    """Mock configuration dictionary."""
    return {
        "START_TIME": "2024-01-03T10:00:00Z",
        "SNOWFLAKE_USER": "test_user",
        "SNOWFLAKE_PASSWORD": "test_pass",
    }


# Test get_formatted_params function
@pytest.mark.parametrize(
    "params_template,org_id,start_date,end_date,expected",
    [
        (
            "%s/usageCost?from_date=%s&to_date=%s",
            "org-123",
            "2024-01-01",
            "2024-01-02",
            "org-123/usageCost?from_date=2024-01-01&to_date=2024-01-02",
        ),
        (
            "%s/billing?start=%s&end=%s",
            "org-456",
            "2024-02-01",
            "2024-02-28",
            "org-456/billing?start=2024-02-01&end=2024-02-28",
        ),
    ],
)
def test_get_formatted_params(params_template, org_id, start_date, end_date, expected):
    """Test parameter formatting with various inputs."""
    result = get_formatted_params(
        params_template=params_template,
        organization_id=org_id,
        formatted_start_date=start_date,
        formatted_end_date=end_date,
    )
    assert result == expected


# Test construct_url function
@pytest.mark.parametrize(
    "base_url,api_path,query_params,expected",
    [
        (
            "https://api.example.com/v1/",
            "organizations/",
            "123/usage?from=2024-01-01&to=2024-01-02",
            "https://api.example.com/v1/organizations/123/usage?from=2024-01-01&to=2024-01-02",
        ),
        (
            "https://api.test.com/",
            "billing/",
            "456/cost?start=2024-02-01",
            "https://api.test.com/billing/456/cost?start=2024-02-01",
        ),
    ],
)
def test_construct_url(base_url, api_path, query_params, expected):
    """Test URL construction with various parameters."""
    result = construct_url(base=base_url, api_path=api_path, query_params=query_params)
    assert result == expected


# Test get_formatted_dates function
@pytest.mark.parametrize(
    "start_date,end_date,expected_start,expected_end",
    [
        (
            datetime.datetime(2024, 1, 1, 10, 30, 45),
            datetime.datetime(2024, 1, 2, 15, 45, 30),
            "2024-01-01",
            "2024-01-02",
        ),
        (
            datetime.datetime(2024, 12, 31, 23, 59, 59),
            datetime.datetime(2025, 1, 1, 0, 0, 1),
            "2024-12-31",
            "2025-01-01",
        ),
    ],
)
def test_get_formatted_dates(start_date, end_date, expected_start, expected_end):
    """Test date formatting with various datetime inputs."""
    result = get_formatted_dates(start_date=start_date, end_date=end_date)

    assert result["start"] == expected_start
    assert result["end"] == expected_end
    assert isinstance(result, dict)
    assert len(result) == 2


@patch("extract.clickhouse_billing.src.execute.json_utils")
@patch("extract.clickhouse_billing.src.execute.config")
def test_get_usage_cost_success(mock_config, mock_json_utils, sample_endpoint):
    """Test successful usage cost retrieval."""
    # Setup mocks
    mock_config.base_url = "https://api.test.com/v1/"
    mock_json_utils.get_response_as_dict.return_value = [{"cost": 100}]

    # Test data
    organization_id = "org-123"
    start_date = "2024-01-01"
    end_date = "2024-01-02"
    environment = "DEV"

    # Execute
    result = get_usage_cost(
        endpoint=sample_endpoint,
        formatted_start_date=start_date,
        formatted_end_date=end_date,
        organization_id=organization_id,
        environment_id=environment,
    )

    # Verify
    assert result == [{"cost": 100}]
    mock_json_utils.get_response_as_dict.assert_called_once()


@patch("extract.clickhouse_billing.src.execute.upload_to_snowflake")
@patch("extract.clickhouse_billing.src.execute.json.dump")
@patch("extract.clickhouse_billing.src.execute.open", new_callable=mock_open)
@patch("extract.clickhouse_billing.src.execute.config")
def test_upload_data_to_snowflake(
    mock_config, mock_file, mock_json_dump, mock_upload, sample_results
):
    """Test data upload to Snowflake."""
    mock_config.encoding = "utf-8"
    table_name = "TEST_TABLE"
    upload_data_to_snowflake(results=sample_results, table=table_name)

    mock_file.assert_called_once_with(
        "clickhouse_billing.json", mode="w", encoding="utf-8"
    )
    mock_json_dump.assert_called_once_with(sample_results, mock_file())
    mock_upload.assert_called_once_with(
        file="clickhouse_billing.json", table_name=table_name
    )


@patch("extract.clickhouse_billing.src.execute.upload_data_to_snowflake")
@patch("extract.clickhouse_billing.src.execute.json_utils")
def test_process_endpoint_results_with_data(mock_json_utils, mock_upload):
    """Test processing endpoint results with valid data."""

    test_results = [
        {"cost": 100.50, "date": "2024-01-01", "service": "compute"},
        {"cost": 75.25, "date": "2024-01-02", "service": "storage"},
    ]
    table_name = "TEST_TABLE"
    environment_name = "DEV"

    enriched_data = [
        {
            "cost": 100.50,
            "date": "2024-01-01",
            "service": "compute",
            "environment_name": "DEV",
        },
        {
            "cost": 75.25,
            "date": "2024-01-02",
            "service": "storage",
            "environment_name": "DEV",
        },
    ]
    filtered_data = enriched_data.copy()

    mock_json_utils.enrich_json.return_value = enriched_data
    mock_json_utils.filter_columns.return_value = filtered_data

    process_endpoint_results(
        results=test_results, table_name=table_name, environment_name=environment_name
    )

    mock_json_utils.enrich_json.assert_called_once_with(
        data=test_results, enrichment_data=("environment_name", environment_name)
    )

    mock_json_utils.filter_columns.assert_called_once_with(
        data=enriched_data, filter_list=["requestId", "status", "locked"]
    )

    mock_upload.assert_called_once_with(results=filtered_data, table=table_name)


@patch("extract.clickhouse_billing.src.execute.info")
def test_process_endpoint_results_no_data(mock_info):
    """Test processing endpoint results when no data exists."""
    table_name = "TEST_TABLE"
    environment_name = "DEV"

    process_endpoint_results(
        results=[], table_name=table_name, environment_name=environment_name
    )

    mock_info.assert_called_once_with(
        f"No results found for environment_name: {environment_name} for table: {table_name}"
    )


@patch("extract.clickhouse_billing.src.execute.snowflake_stage_load_copy_remove")
@patch("extract.clickhouse_billing.src.execute.snowflake_engine_factory")
@patch("extract.clickhouse_billing.src.execute.config")
def test_upload_to_snowflake(mock_config, mock_engine_factory, mock_stage_load):
    """Test Snowflake upload functionality."""

    mock_config.schema_name = "TEST_SCHEMA"
    mock_config.snowflake_stage = "clickhouse_billing_stage"
    mock_config.snowflake_role = "LOADER"
    mock_engine = Mock()
    mock_engine_factory.return_value = mock_engine

    file_name = "test_file.json"
    table_name = "TEST_TABLE"

    with patch(
        "extract.clickhouse_billing.src.execute.config_dict", {"test": "config"}
    ):
        upload_to_snowflake(file=file_name, table_name=table_name)

    mock_engine_factory.assert_called_once_with({"test": "config"}, "LOADER")
    mock_stage_load.assert_called_once_with(
        file=file_name,
        stage="TEST_SCHEMA.clickhouse_billing_stage",
        table_path="TEST_SCHEMA.TEST_TABLE",
        engine=mock_engine,
        on_error="ABORT_STATEMENT",
    )


@patch("extract.clickhouse_billing.src.execute.process_endpoint_results")
@patch("extract.clickhouse_billing.src.execute.get_usage_cost")
@patch("extract.clickhouse_billing.src.execute.config")
def test_extract_endpoint_data(
    mock_config, mock_get_usage_cost, mock_process_results, sample_dates
):
    """Test endpoint data extraction."""

    mock_config.environment_data = {
        "DEV": {"organization_id": "org-123", "name": "name-123"},
        "PROD": {"organization_id": "org-456", "name": "name-456"},
    }
    mock_config.endpoints = [{"name": "usage_cost", "table_name": "USAGE_COST"}]

    mock_get_usage_cost.return_value = [{"cost": 100}]

    extract_endpoint_data(
        start_date=sample_dates["start"], end_date=sample_dates["end"]
    )

    assert mock_get_usage_cost.call_count == 2
    assert mock_process_results.call_count == 2


@patch("extract.clickhouse_billing.src.execute.extract_endpoint_data")
@patch("extract.clickhouse_billing.src.execute.date_parser.parse")
@patch("extract.clickhouse_billing.src.execute.config")
def test_load_endpoints(
    mock_config, mock_date_parser, mock_extract_data, mock_config_dict
):
    """Test the main load_endpoints function."""

    mock_config.overlapping_hours = 2
    mock_config.backfill_hours = 24

    start_time = datetime.datetime(2024, 1, 3, 10, 0, 0)
    mock_date_parser.return_value = start_time

    with patch("extract.clickhouse_billing.src.execute.config_dict", mock_config_dict):
        load_endpoints()

    mock_date_parser.assert_called_once_with("2024-01-03T10:00:00Z")
    mock_extract_data.assert_called_once()

    call_args = mock_extract_data.call_args
    end_date = call_args.kwargs["end_date"]
    start_date = call_args.kwargs["start_date"]

    expected_end_date = start_time - datetime.timedelta(hours=2)
    expected_start_date = expected_end_date - datetime.timedelta(hours=24)

    assert end_date == expected_end_date
    assert start_date == expected_start_date


def test_get_formatted_params_empty_values():
    """Test parameter formatting with empty values."""

    with pytest.raises(TypeError):
        _ = get_formatted_params("", "", "", "")


def test_construct_url_empty_params():
    """Test URL construction with empty parameters."""
    result = construct_url("https://api.test.com/", "endpoint/", "")
    assert result == "https://api.test.com/endpoint/"


@pytest.mark.parametrize(
    "results,expected_calls",
    [
        ([], 0),  # No results, no upload
        ([{"data": "test"}], 1),  # Has results, should upload
        (None, 0),  # None results, no upload
    ],
)
@patch("extract.clickhouse_billing.src.execute.upload_data_to_snowflake")
@patch("extract.clickhouse_billing.src.execute.json_utils")
def test_process_endpoint_results_edge_cases(
    mock_json_utils, mock_upload, results, expected_calls
):
    """Test process_endpoint_results with edge cases."""
    mock_json_utils.enrich_json.return_value = results if results else []

    process_endpoint_results(
        results=results, table_name="TEST_TABLE", environment_name="TEST_ENV"
    )

    assert mock_upload.call_count == expected_calls


@patch("extract.clickhouse_billing.src.execute.json_utils")
@patch("extract.clickhouse_billing.src.execute.config")
def test_get_usage_cost_integration(mock_config, mock_json_utils, sample_endpoint):
    """Integration test for get_usage_cost function."""

    mock_config.base_url = "https://api.clickhouse.cloud/v1/"
    expected_response = [
        {"cost": 150.75, "date": "2024-01-01", "service": "compute"},
        {"cost": 89.25, "date": "2024-01-01", "service": "storage"},
    ]
    mock_json_utils.get_response_as_dict.return_value = expected_response

    result = get_usage_cost(
        endpoint=sample_endpoint,
        formatted_start_date="2024-01-01",
        formatted_end_date="2024-01-02",
        organization_id="test-org-123",
        environment_id="PROD",
    )

    assert result == expected_response
    assert len(result) == 2
    assert all(isinstance(item, dict) for item in result)

    call_args = mock_json_utils.get_response_as_dict.call_args
    expected_url = "https://api.clickhouse.cloud/v1/organizations/test-org-123/usageCost?from_date=2024-01-01&to_date=2024-01-02"
    assert call_args.kwargs["url"] == expected_url
    assert call_args.kwargs["environment"] == "PROD"
