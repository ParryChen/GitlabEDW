"""
Utils module for ClickHouse Billing
"""
import json
import os
from dataclasses import dataclass
from os import environ as env
from pathlib import Path
from typing import Dict, List

import requests
import yaml
from requests.auth import HTTPBasicAuth


@dataclass
class Config:
    """Configuration class loaded from YAML file."""

    base_url: str
    encoding: str
    schema_name: str
    backfill_hours: int
    overlapping_hours: int
    snowflake_stage: str
    snowflake_role: str
    endpoints: List[Dict[str, str]]
    environment_data: Dict[str, Dict[str, str]]

    @classmethod
    def from_yaml(
        cls,
        config_path: str = f"{os.path.abspath(os.path.join(os.path.dirname(__file__)))}/config.yaml",
    ) -> "Config":
        """Load configuration from YAML file."""
        config_file = Path(config_path)

        if not config_file.exists():
            raise FileNotFoundError(f"Configuration file not found: {config_path}")

        try:
            with open(file=config_file, mode="r", encoding="utf8") as file:
                config_data = yaml.safe_load(file)

            return cls(**config_data)

        except yaml.YAMLError as exc:
            raise ValueError(f"Invalid YAML configuration: {exc}") from exc
        except TypeError as exc:
            raise ValueError(f"Configuration structure mismatch: {exc}") from exc


class JsonUtils:
    """
    Utils class for json transformation and filtering
    """

    def __init__(self):
        pass

    def get_response(self, url: str, environment_name: str) -> requests.Response:
        """Get response from the server with basic authentication."""

        # Get credentials - fail fast if missing
        username = env.get(f"CLICKHOUSE_BILLING_KEY_ID_{environment_name.upper()}")
        password = env.get(f"CLICKHOUSE_BILLING_API_KEY_{environment_name.upper()}")

        if not username or not password:
            raise ValueError(f"Missing credentials for environment: {environment_name}")

        try:
            response = requests.get(
                url=url, timeout=120, auth=HTTPBasicAuth(username, password)
            )

            response.raise_for_status()
            return response

        except requests.ConnectionError as exc:
            raise ConnectionError(f"Connection failed for {url}: {exc}") from exc
        except requests.HTTPError as exc:
            raise requests.HTTPError(
                f"HTTP error {response.status_code} for {url}: {exc}"
            ) from exc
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

    def get_response_as_dict(self, url: str, environment: str):
        """
        get prepared response in json format
        """
        response = self.get_response(url=url, environment_name=environment)

        return self.convert_response_to_json(response=response)

    @staticmethod
    def enrich_json(data: dict, enrichment_data: tuple) -> dict:
        """
        Enriches JSON data with additional fields from enrichment data tuple.

        Args:
            data: Original dictionary to enrich
            enrichment_data: Tuple containing key-value pair to add to the data
                in format (field_name, field_value)

        Returns:
            Dictionary with added enrichment fields
        """
        if not isinstance(data, dict):
            raise TypeError("Input data must be a dictionary")

        if not isinstance(enrichment_data, tuple) or len(enrichment_data) != 2:
            raise ValueError("Enrichment data must be a 2-element tuple")

        enriched_data = data.copy()
        field_name, field_value = enrichment_data
        enriched_data[field_name] = field_value

        return enriched_data

    def filter_columns(self, data, filter_list=None) -> dict:
        """
        Recursively filter_apply dictionary by dropping specified columns.

        """
        if not isinstance(data, dict):
            return data
        if not filter_list:
            return data.copy()

        filter_apply = filter_list
        if filter_list is None:
            filter_apply = []

        filtered = {}

        for key, value in data.items():
            if key in filter_list:
                continue

            if isinstance(value, dict):
                nested_result = self.filter_columns(value, filter_apply)
                filtered[key] = nested_result
            elif isinstance(value, list):
                filtered_list = []
                for item in value:
                    if isinstance(item, dict):
                        nested_result = self.filter_columns(item, filter_apply)
                        filtered_list.append(nested_result)
                    else:
                        filtered_list.append(item)
                filtered[key] = filtered_list
            else:
                filtered[key] = value

        return filtered
