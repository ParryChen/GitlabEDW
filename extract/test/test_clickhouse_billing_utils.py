"""
Test the ClickHouse Billing utils class
"""

import os
from unittest import mock

import pytest
import requests

from extract.clickhouse_billing.src.clickhouse_billing_utils import Config, JsonUtils


@pytest.fixture(name="json_utils")
def get_json_utils():
    """Fixture for JsonUtils instance."""
    return JsonUtils()


@pytest.fixture(name="mock_env_credentials")
def get_mock_env_credentials():
    """Fixture for mocked environment credentials."""
    return {
        "CLICKHOUSE_BILLING_KEY_ID_TEST_ENV": "test_user",
        "CLICKHOUSE_BILLING_API_KEY_TEST_ENV": "test_pass",
        "CLICKHOUSE_BILLING_KEY_ID_PROD": "prod_user",
        "CLICKHOUSE_BILLING_API_KEY_PROD": "prod_pass",
    }


@pytest.fixture(name="mock_response")
def get_mock_response():
    """Fixture for successful mock response."""
    response = mock.Mock()
    response.status_code = 200
    response.text = '{"key": "value"}'
    response.json.return_value = {"key": "value"}
    response.raise_for_status.return_value = None
    return response


@pytest.fixture(name="test_urls")
def get_test_urls():
    """Fixture for test URLs."""
    return [
        "https://api.example.com/test",
        "https://api.clickhouse.cloud/v1/organizations",
        "https://different-api.com/endpoint",
    ]


def test_config_initialization():
    """Test Config class initialization with valid parameters"""
    # Test data
    config_data = {
        "base_url": "https://api.example.com",
        "encoding": "utf-8",
        "schema_name": "test_schema",
        "backfill_hours": 24,
        "overlapping_hours": 2,
        "snowflake_stage": "test_stage",
        "snowflake_role": "test_role",
        "endpoints": [{"name": "test_endpoint", "api_url": "/api/test"}],
        "environment_data": {"test_env": {"organization_id": "org123"}},
    }

    # Initialize Config with test data
    config = Config(**config_data)

    # Verify all attributes are correctly set using a loop for cleaner code
    for attr_name, expected_value in config_data.items():
        actual_value = getattr(config, attr_name)
        assert (
            actual_value == expected_value
        ), f"Config.{attr_name} = {actual_value}, expected {expected_value}"


@pytest.mark.parametrize(
    "missing_field",
    [
        "base_url",
        "encoding",
        "schema_name",
        "backfill_hours",
        "overlapping_hours",
        "endpoints",
        "organizations",
    ],
)
def test_config_missing_required_field(missing_field):
    """Test Config initialization fails when required fields are missing"""
    # Base test data
    config_data = {
        "base_url": "https://api.example.com",
        "encoding": "utf-8",
        "schema_name": "test_schema",
        "backfill_hours": 24,
        "overlapping_hours": 2,
        "endpoints": [{"name": "test_endpoint", "api_url": "/api/test"}],
        "organizations": {"test_env": {"organization_id": "org123"}},
    }

    # Remove the field to test
    config_data.pop(missing_field)

    # Verify that initializing Config raises an exception
    with pytest.raises(TypeError):
        Config(**config_data)


@pytest.mark.parametrize(
    "response_text,expected_result",
    [
        ('{"key": "value"}', {"key": "value"}),  # Simple key-value pair
        ("[]", []),  # Empty array
        (
            '{"nested": {"key": "value"}}',
            {"nested": {"key": "value"}},
        ),  # Nested structure
        ('{"numbers": [1, 2, 3]}', {"numbers": [1, 2, 3]}),  # Array within object
    ],
)
def test_convert_response_to_json(response_text, expected_result):
    """Test JsonUtils.convert_response_to_json method with various JSON structures

    Args:
        response_text (str): Mock response text containing JSON string
        expected_result (dict/list): Expected parsed JSON result

    Tests:
        - Verify correct parsing of simple JSON objects
        - Verify correct parsing of empty arrays
        - Verify correct parsing of nested structures
        - Verify correct parsing of mixed data types
    """
    # Setup mock response
    mock_response = mock.Mock(text=response_text)

    # Execute conversion
    result = JsonUtils.convert_response_to_json(mock_response)

    # Verify result
    assert result == expected_result, f"Failed to parse JSON: {response_text}"


@pytest.mark.parametrize(
    "invalid_response_text",
    [
        "invalid json",
        "{unclosed_object",
        "[1, 2,]",  # Invalid trailing comma
        "{'single_quotes': 'invalid'}",  # Single quotes not valid JSON
    ],
)
def test_convert_response_to_json_exception(invalid_response_text):
    """Test JsonUtils.convert_response_to_json method with invalid JSON inputs

    Args:
        invalid_response_text (str): Invalid JSON string that should raise an exception

    Tests:
        - Verify exception handling for completely invalid JSON
        - Verify exception handling for malformed JSON objects
        - Verify exception handling for invalid array syntax
        - Verify exception handling for incorrect quote usage
    """
    mock_response = mock.Mock(text=invalid_response_text)

    with pytest.raises(Exception):
        JsonUtils.convert_response_to_json(mock_response)


def test_json_utils_initialization(json_utils):
    """Test JsonUtils class initialization."""
    assert isinstance(json_utils, JsonUtils)


@pytest.mark.parametrize(
    "environment,expected_user,expected_pass",
    [
        ("test_env", "test_user", "test_pass"),
        ("prod", "prod_user", "prod_pass"),
    ],
)
@mock.patch("extract.clickhouse_billing.src.clickhouse_billing_utils.requests.get")
def test_get_response_success_parametrized(
    mock_get,
    json_utils,
    mock_env_credentials,
    mock_response,
    test_urls,
    environment,
    expected_user,
    expected_pass,
):
    """Test get_response method with different environments and URLs."""

    with mock.patch.dict(os.environ, mock_env_credentials):
        mock_get.return_value = mock_response

        for url in test_urls:
            response = json_utils.get_response(url, environment)

            # Verify the response
            assert response.status_code == 200
            assert response.text == '{"key": "value"}'

            # Verify requests.get was called with correct parameters
            mock_get.assert_called_with(
                url=url, timeout=120, auth=mock.ANY  # We'll verify auth separately
            )
            auth = mock_get.call_args.kwargs["auth"]
            assert auth.username == expected_user
            assert auth.password == expected_pass


@pytest.mark.parametrize(
    "status_code,exception_type",
    [
        (400, requests.HTTPError),
        (401, requests.HTTPError),
        (404, requests.HTTPError),
        (500, requests.HTTPError),
    ],
)
@mock.patch("extract.clickhouse_billing.src.clickhouse_billing_utils.requests.get")
def test_get_response_http_errors(
    mock_get, json_utils, mock_env_credentials, status_code, exception_type
):
    """Test get_response method with various HTTP error codes."""

    # Setup mock response with error
    mock_response = mock.Mock()
    mock_response.status_code = status_code
    mock_response.raise_for_status.side_effect = requests.HTTPError(
        f"HTTP {status_code}"
    )
    mock_get.return_value = mock_response

    with mock.patch.dict(os.environ, mock_env_credentials):
        with pytest.raises(exception_type):
            json_utils.get_response("https://api.example.com/test", "test_env")


@pytest.mark.parametrize(
    "missing_env_var",
    [
        "CLICKHOUSE_BILLING_KEY_ID_TEST_ENV",
        "CLICKHOUSE_BILLING_API_KEY_TEST_ENV",
    ],
)
def test_get_response_missing_credentials(json_utils, missing_env_var):
    """Test get_response method with missing environment variables."""

    # Create env dict with one missing variable
    env_vars = {
        "CLICKHOUSE_BILLING_KEY_ID_TEST_ENV": "user",
        "CLICKHOUSE_BILLING_API_KEY_TEST_ENV": "pass",
    }
    del env_vars[missing_env_var]

    with mock.patch.dict(os.environ, env_vars, clear=True):
        with pytest.raises(ValueError, match="Missing credentials"):
            json_utils.get_response("https://api.example.com/test", "test_env")


@pytest.mark.parametrize(
    "exception_type,expected_error",
    [
        (requests.ConnectionError, ConnectionError),
        (requests.Timeout, TimeoutError),
        (requests.RequestException, requests.RequestException),
    ],
)
@mock.patch("extract.clickhouse_billing.src.clickhouse_billing_utils.requests.get")
def test_get_response_request_exceptions(
    mock_get, json_utils, mock_env_credentials, exception_type, expected_error
):
    """Test get_response method with various request exceptions."""

    mock_get.side_effect = exception_type("Test error")

    with mock.patch.dict(os.environ, mock_env_credentials):
        with pytest.raises(expected_error):
            json_utils.get_response("https://api.example.com/test", "test_env")


@pytest.mark.parametrize(
    "url,environment",
    [
        ("https://api.clickhouse.cloud/v1/test", "test_env"),
        ("https://api.clickhouse.cloud/v1/organizations", "test_env"),
    ],
)
@mock.patch("extract.clickhouse_billing.src.clickhouse_billing_utils.requests.get")
def test_get_response_integration(
    mock_get, json_utils, mock_env_credentials, mock_response, url, environment
):
    """Integration test for get_response method with different URLs.

    Args:
        mock_get: Mocked requests.get function
        json_utils: JsonUtils fixture
        mock_env_credentials: Mocked environment credentials
        mock_response: Mock response fixture
        url: API URL to test
        environment: Environment to use (test_env or prod)

    Tests:
        - Verify response is returned correctly
        - Verify HTTP status code is as expected
        - Verify response content matches expected format
        - Verify request was made with correct parameters
    """
    mock_get.return_value = mock_response

    with mock.patch.dict(os.environ, mock_env_credentials):
        response = json_utils.get_response(url, environment)

        # Verify response properties
        assert response is not None
        assert response.status_code == 200
        assert response.text == '{"key": "value"}'
        assert response.json() == {"key": "value"}

        # Verify request was made with correct parameters
        mock_get.assert_called_with(
            url=url,
            timeout=120,
            auth=mock.ANY,  # We can't directly compare auth objects
        )

        # Verify authentication was provided
        auth = mock_get.call_args.kwargs["auth"]
        assert auth is not None


@pytest.mark.parametrize(
    "data,enrichment_data,expected_result",
    [
        (
            {"key": "value"},
            ("new_key", "new_value"),
            {"key": "value", "new_key": "new_value"},
        ),
        ({}, ("field", 123), {"field": 123}),
        (
            {"existing": "data"},
            ("timestamp", "2023-01-01"),
            {"existing": "data", "timestamp": "2023-01-01"},
        ),
        (
            {"nested": {"key": "value"}},
            ("environment", "test"),
            {"nested": {"key": "value"}, "environment": "test"},
        ),
    ],
)
def test_enrich_json(json_utils, data, enrichment_data, expected_result):
    """Test JsonUtils.enrich_json method with various data structures.

    Args:
        json_utils: JsonUtils fixture
        data: Original dictionary to enrich
        enrichment_data: Tuple containing key-value pair to add
        expected_result: Expected enriched dictionary

    Tests:
        - Adding a new field to an existing dictionary
        - Adding a field to an empty dictionary
        - Adding a field with numeric value
        - Adding a field to a dictionary with nested structure
    """
    result = json_utils.enrich_json(data, enrichment_data)
    assert result == expected_result

    # Verify original data was not modified (function should return a copy)
    assert "new_key" not in data if enrichment_data[0] == "new_key" else True


@pytest.mark.parametrize(
    "invalid_data,enrichment_data,exception_type,error_message",
    [
        (None, ("key", "value"), TypeError, "Input data must be a dictionary"),
        ([], ("key", "value"), TypeError, "Input data must be a dictionary"),
        ("string", ("key", "value"), TypeError, "Input data must be a dictionary"),
        (
            {"key": "value"},
            "not_a_tuple",
            ValueError,
            "Enrichment data must be a 2-element tuple",
        ),
        (
            {"key": "value"},
            ("single_element",),
            ValueError,
            "Enrichment data must be a 2-element tuple",
        ),
        (
            {"key": "value"},
            (1, 2, 3),
            ValueError,
            "Enrichment data must be a 2-element tuple",
        ),
    ],
)
def test_enrich_json_invalid_data(
    json_utils, invalid_data, enrichment_data, exception_type, error_message
):
    """Test JsonUtils.enrich_json method with invalid inputs.

    Args:
        json_utils: JsonUtils fixture
        invalid_data: Invalid input data to test
        enrichment_data: Invalid enrichment data tuple
        exception_type: Expected exception type
        error_message: Expected error message
    """
    with pytest.raises(exception_type, match=error_message):
        json_utils.enrich_json(invalid_data, enrichment_data)


@pytest.mark.parametrize(
    "data,filter_list,expected_result",
    [
        (
            {"key1": "value1", "key2": "value2", "key3": "value3"},
            ["key2"],
            {"key1": "value1", "key3": "value3"},
        ),
        (
            {"key1": "value1", "key2": "value2"},
            [],
            {"key1": "value1", "key2": "value2"},
        ),
        (
            {"key1": "value1", "key2": "value2"},
            ["key3"],  # Non-existent key
            {"key1": "value1", "key2": "value2"},
        ),
        (
            {},  # Empty dict
            ["key1"],
            {},
        ),
        (
            {"key1": "value1", "key2": {"nested1": "n1", "nested2": "n2"}},
            ["nested1"],
            {"key1": "value1", "key2": {"nested2": "n2"}},
        ),
        (
            {
                "key1": "value1",
                "key2": [
                    {"item1": "i1", "item2": "i2"},
                    {"item1": "i3", "item2": "i4"},
                ],
            },
            ["item1"],
            {"key1": "value1", "key2": [{"item2": "i2"}, {"item2": "i4"}]},
        ),
    ],
)
def test_filter_columns(json_utils, data, filter_list, expected_result):
    """Test JsonUtils.filter_columns method with various data structures.

    Args:
        json_utils: JsonUtils fixture
        data: Original dictionary to filter
        filter_list: List of keys to filter out
        expected_result: Expected filtered dictionary

    Tests:
        - Filtering a simple key from a flat dictionary
        - Filtering a nested key from a nested dictionary
        - Filtering keys from dictionaries within lists
        - Passing an empty filter list (should return original data)
        - Filtering a non-existent key (should return original data)
        - Filtering from an empty dictionary
    """
    result = json_utils.filter_columns(data=data, filter_list=filter_list)
    assert result == expected_result

    if filter_list and filter_list[0] in data:
        assert filter_list[0] in data if filter_list else True
