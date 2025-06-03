"""
Extracts data from the ClickHouse Billing API event stream
"""
import datetime
import json
import sys
from logging import basicConfig, info
from os import environ as env
from typing import Any, Callable, Dict

from clickhouse_billing_utils import Config, JsonUtils
from dateutil import parser as date_parser
from fire import Fire
from gitlabdata.orchestration_utils import (
    snowflake_engine_factory,
    snowflake_stage_load_copy_remove,
)

config_dict = env.copy()
config = Config.from_yaml()
json_utils = JsonUtils()


def get_formatted_params(
    params_template,
    organization_id,
    formatted_start_date,
    formatted_end_date,
) -> str:
    """
    Formats the query parameters with pagination values
    """
    try:
        return params_template % (
            organization_id,
            formatted_start_date,
            formatted_end_date,
        )
    except (TypeError, ValueError) as exc:
        raise TypeError(
            f"Failed to format template '{params_template}' with parameters: "
            f"organization_id='{organization_id}', start_date='{formatted_start_date}', "
            f"end_date='{formatted_end_date}'. Error: {str(exc)}"
        ) from exc


def construct_url(base: str, api_path, query_params: str) -> str:
    """
    Constructs the full API URL with parameters
    """
    base_url = f"{base}{api_path}"
    return f"{base_url}{query_params}"


def get_usage_cost(
    endpoint: dict,
    formatted_start_date,
    formatted_end_date,
    organization_id: str,
    environment_id: str,
) -> dict:
    """
    Get document data from the API with pagination support

    Args:
        endpoint (dict): Dictionary containing API endpoint configuration
        formatted_start_date (str): Start date in YYYY-MM-DD format
        formatted_end_date (str): End date in YYYY-MM-DD format

    Returns:
        list: List of flattened JSON responses from the API
    """

    params = get_formatted_params(
        params_template=endpoint.get("params"),
        organization_id=organization_id,
        formatted_start_date=formatted_start_date,
        formatted_end_date=formatted_end_date,
    )

    url = construct_url(
        base=config.base_url, api_path=endpoint["api_url"], query_params=params
    )

    return json_utils.get_response_as_dict(url=url, environment=environment_id)


def upload_data_to_snowflake(results: list, table: str):
    """

    :param results:
    :return:
    """
    info("... Start upload_data_to_snowflake")
    file_name = "clickhouse_billing.json"

    with open(file_name, mode="w", encoding=config.encoding) as outfile:
        json.dump(results, outfile)

    upload_to_snowflake(file=file_name, table_name=table)

    info("... End upload_data_to_snowflake")


def process_endpoint_results(
    results: dict, table_name: str, environment_name: str
) -> None:
    """
    Process and upload results to Snowflake if results exist

    Args:
        results (dict): List of results to process
        table_name (str): Name of the table to upload to
        environment_name: Environment name to enrich with results.
    """
    if results:
        enriched_results = json_utils.enrich_json(
            data=results, enrichment_data=("environment_name", environment_name)
        )

        filtered_results = json_utils.filter_columns(
            data=enriched_results, filter_list=["requestId", "status", "locked"]
        )

        upload_data_to_snowflake(results=filtered_results, table=table_name)
    else:
        info(
            f"No results found for environment_name: {environment_name} for table: {table_name}"
        )


def get_formatted_dates(
    start_date: datetime.datetime, end_date: datetime.datetime
) -> dict:
    """
    Format dates for API requests

    Args:
        start_date (datetime.datetime): Start date to format
        end_date (datetime.datetime): End date to format

    Returns:
        dict: Dictionary containing formatted start and end dates
    """
    return {
        "start": start_date.strftime("%Y-%m-%d"),
        "end": end_date.strftime("%Y-%m-%d"),
    }


def extract_endpoint_data(
    start_date: datetime.datetime, end_date: datetime.datetime
) -> None:
    """
    Get the data from the API and load it into Snowflake for each configured endpoint.

    Args:
        start_date (datetime.datetime): Start date for data extraction
        end_date (datetime.datetime): End date for data extraction
    """
    formatted_dates = get_formatted_dates(start_date, end_date)

    for environment_id, environment_details in config.environment_data.items():
        process_environment_endpoints(
            environment_id=environment_id,
            environment_details=environment_details,
            formatted_dates=formatted_dates,
        )


def process_environment_endpoints(
    environment_id: str, environment_details: dict, formatted_dates: dict
) -> None:
    """
    Process all endpoints for a specific environment.

    Args:
        environment_id (str): Name of the environment being processed
        environment_details (dict): Configuration details for the environment
        formatted_dates (dict): Dictionary with formatted start and end dates
    """
    organization_id = environment_details["organization_id"]
    environment_name = environment_details["name"]

    endpoint_handlers: Dict[str, Callable[[Any], Dict[Any, Any]]] = {
        "usage_cost": lambda ep: get_usage_cost(
            endpoint=ep,
            formatted_start_date=formatted_dates["start"],
            formatted_end_date=formatted_dates["end"],
            organization_id=organization_id,
            environment_id=environment_id,
        ),
    }

    for endpoint in config.endpoints:
        endpoint_name = endpoint.get("name")
        table_name = endpoint.get("table_name")

        info(
            f"Processing endpoint: {endpoint_name} for environment: {environment_name}"
        )

        handler: Callable[[Any], Dict[Any, Any]] = endpoint_handlers.get(
            endpoint_name, lambda _: {}
        )
        results: Dict[Any, Any] = handler(endpoint)

        process_endpoint_results(
            results=results,
            table_name=table_name,
            environment_name=environment_name,
        )


def upload_to_snowflake(file: str, table_name: str) -> None:
    """
    Upload data to Snowflake
    """
    info("START: Uploading data to Snowflake")
    snowflake_engine = snowflake_engine_factory(config_dict, config.snowflake_role)

    snowflake_stage_load_copy_remove(
        file=file,
        stage=f"{config.schema_name}.{config.snowflake_stage}",
        table_path=f"{config.schema_name}.{table_name}",
        engine=snowflake_engine,
        on_error="ABORT_STATEMENT",
    )
    info("END: Uploading data to Snowflake")


def load_endpoints():
    """
    CLI main function, starting point for setting up engine and processing data.
    """

    # This extends the time window to handle late processing on the API.

    end_date = date_parser.parse(config_dict["START_TIME"]) - datetime.timedelta(
        hours=config.overlapping_hours
    )
    start_date = end_date - datetime.timedelta(hours=config.backfill_hours)

    info(
        f"Running from {start_date.strftime('%Y-%m-%d')} to {end_date.strftime('%Y-%m-%d')}"
    )

    extract_endpoint_data(start_date=start_date, end_date=end_date)


if __name__ == "__main__":
    basicConfig(stream=sys.stdout, level=20)
    info("Start.")
    Fire(load_endpoints)
    info("Complete.")
