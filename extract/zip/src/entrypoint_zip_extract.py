"""
 This is main code base to kick of the zip extraction.
"""

import os
import sys
from logging import basicConfig, getLogger, info

import fire
from zip_agreements_extract import zip_agreements_extract
from zip_requests_and_vendors_extract import zip_requests_extract
from zip_requests_and_vendors_extract import zip_vendors_extract

config_dict = os.environ.copy()

if __name__ == "__main__":
    basicConfig(stream=sys.stdout, level=20)
    getLogger("snowflake.connector.cursor").disabled = True
    fire.Fire(
        {
            "vendors": zip_vendors_extract,
            "requests": zip_requests_extract,
            "agreements": zip_agreements_extract,
        }
    )
    info("Complete.")
