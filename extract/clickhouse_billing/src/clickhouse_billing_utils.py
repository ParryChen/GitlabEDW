"""
Utils module for ClickHouse Billing
"""
import json
from dataclasses import dataclass
from os import environ as env
from requests.auth import HTTPBasicAuth
import requests


@dataclass
class Config:
    """
    Configuration class
    """

    endpoints = [
        {
            "name": "usage_cost",
            "api_url": "organizations/",
            "params": "%s/usageCost?from_date=%s&to_date=%s",
            "table_name": "USAGE_COST",
        },
    ]
    organizations = {
        "DEV": {"organization_id": "9b422269-5412-44e3-b628-3a1aaf6ff477"},
        "PROD": {"organization_id": "6810ca8d-8564-4cc6-893a-8c4a340fba7e"},
    }
    base_url = "https://api.clickhouse.cloud/v1/"
    encoding = "utf-8"
    schema_name: str = "CLICKHOUSE_BILLING"
    backfill_hours = 24
    overlapping_hours = 2


class JsonUtils:
    """
    Utils class for json transformation and filtering
    """

    def __init__(self):
        pass

    def get_response(self, url: str, environment: str) -> requests.Response:
        """Get response from the server with basic authentication."""

        # Get credentials - fail fast if missing
        username = env.get(f"CLICKHOUSE_BILLING_KEY_ID_{environment.upper()}")
        password = env.get(f"CLICKHOUSE_BILLING_API_KEY_{environment.upper()}")

        if not username or not password:
            raise ValueError(f"Missing credentials for environment: {environment}")

        try:
            response = requests.get(
                url=url,
                timeout=120,
                auth=HTTPBasicAuth(username, password)
            )
            response.raise_for_status()
            return response

        except requests.ConnectionError as exc:
            raise ConnectionError(f"Connection failed for {url}: {exc}") from exc
        except requests.HTTPError as exc:
            raise requests.HTTPError(f"HTTP error {response.status_code} for {url}: {exc}") from exc
        except requests.Timeout as exc:
            raise TimeoutError(f"Request timeout for {url}: {exc}") from exc
        except requests.RequestException as exc:
            raise requests.RequestException(f"Request failed for {url}: {exc}") from exc

    @staticmethod
    def convert_response_to_json(response: requests.Response):
        """
        Convert Response object to json
        """
        return json.loads(response.text)

    def get_response_as_dict(self, url:str, environment:str):
        """
        get prepared response in json format
        """
        response = self.get_response(url=url, environment=environment)

        return self.convert_response_to_json(response=response)
