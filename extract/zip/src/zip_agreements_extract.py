"""
Extract Zip data from the Zip API.
"""

import os
from logging import info
from typing import Dict, Union

from zip_utils import (
    get_start_and_end_date,
    upload_events_to_snowflake,
    paginated_api_call,
    truncate_snowflake_table,
)

config_dict = os.environ.copy()

PAGE_SIZE = 100


def get_all_zip_agreements(start_epoch: int, end_epoch: int, table_name: str) -> list:
    """
    Get all agreements directly from the Zip API.

    Args:
        start_epoch: Start timestamp in epoch format
        end_epoch: End timestamp in epoch format
        table_name: API endpoint name ('agreements')

    Returns:
        List of agreement objects
    """
    info(f"Extracting all agreements updated between {start_epoch} and {end_epoch}")

    # Set up parameters for the API call
    params: Dict[str, Union[int, str]] = {
        # Using sort parameters to get the most recent agreements
        "page_size": PAGE_SIZE,
        "sort_by": "updated_at",
        "sort_order": "desc",
    }

    # Make the API call to get all agreements
    agreements = paginated_api_call(params, table_name)

    return agreements


def upload_events_in_chunks(extract_list, table_name, chunk_size=1000):
    """
    Split the data into manageable chunks for Snowflake.

    Args:
        extract_list: List of items to upload
        table_name: Target table name in Snowflake
        chunk_size: Number of items per chunk (default: 1000)
    """
    if not extract_list:
        info(f"No data to upload to {table_name}")
        return

    total_chunks = (len(extract_list) + chunk_size - 1) // chunk_size
    info(
        f"Uploading {len(extract_list)} records to {table_name} in {total_chunks} chunks"
    )
    if table_name == "agreements":  # If table is agreements, truncate it first
        truncate_snowflake_table("zip", table_name)
    for i in range(0, len(extract_list), chunk_size):
        chunk = extract_list[i : i + chunk_size]
        info(
            f"Uploading chunk {i // chunk_size + 1}/{total_chunks} ({len(chunk)} records)"
        )
        upload_events_to_snowflake(chunk, table_name)


def zip_agreements_extract() -> None:
    """
    Main function to extract all agreements and load to Snowflake
    """
    table_name = "agreements"

    # Set start date and end date
    start_epoch, end_epoch = get_start_and_end_date()

    # Get all agreements
    info("Starting extraction of all agreements")
    extract_list = get_all_zip_agreements(start_epoch, end_epoch, table_name)

    # Upload payload to snowflake
    info("Starting upload to Snowflake")
    upload_events_in_chunks(extract_list, table_name)
    info("Agreement extraction and upload complete")


if __name__ == "__main__":
    zip_agreements_extract()
