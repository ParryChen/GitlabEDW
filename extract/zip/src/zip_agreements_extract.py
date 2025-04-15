"""
Extract Zip data from the Zip API.
"""

import os
from logging import info
from typing import Dict, Union
import concurrent.futures
from functools import partial

from zip_utils import (
    get_start_and_end_date,
    paginated_api_call,
    upload_events_to_snowflake,
)

config_dict = os.environ.copy()

PAGE_SIZE = 100


def get_zip_agreements(table_name: str, vendors_list: list, max_workers=10) -> list:
    """
    Get agreements from the Zip API in parallel.
    """
    info(
        f"Extracting agreements for {len(vendors_list)} vendors using parallel processing"
    )
    agreements_list = []

    def fetch_for_vendor(vendor_id):
        params = {"vendor_id": vendor_id, "page_size": PAGE_SIZE}
        return paginated_api_call(params, table_name)

    with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as executor:
        results = list(executor.map(fetch_for_vendor, vendors_list))

    # Flatten the results
    for vendor_agreements in results:
        agreements_list.extend(vendor_agreements)

    return agreements_list


def get_zip_vendor_id_from_requests(
    start_epoch: int, end_epoch: int, table_name: str
) -> list:

    """
    Get vendor information from the Zip API using request IDs.
    """
    info("Extracting the list of vendors from the requests")
    params: Dict[str, Union[int, str]] = {
        "last_updated_after": start_epoch,
        "last_updated_before": end_epoch,
        "page_size": PAGE_SIZE,
    }

    responses = paginated_api_call(params, table_name)
    return [
        response["vendor"]["id"]
        for response in responses
        if response["vendor"] is not None
    ]


def upload_events_in_chunks(extract_list, table_name, chunk_size=1000):
    """Split the data into manageable chunks for Snowflake."""
    for i in range(0, len(extract_list), chunk_size):
        chunk = extract_list[i : i + chunk_size]
        upload_events_to_snowflake(chunk, table_name)


def zip_agreements_extract() -> None:
    """Main function."""
    table_name = "agreements"
    # set start date and end date
    start_epoch, end_epoch = get_start_and_end_date()
    # get vendor ids from requests
    vendors_list = get_zip_vendor_id_from_requests(
        start_epoch=start_epoch, end_epoch=end_epoch, table_name="requests"
    )
    # get agreements from endpoint
    extract_list = get_zip_agreements(table_name, vendors_list)
    # upload payload to snowflake
    upload_events_in_chunks(extract_list, table_name)
