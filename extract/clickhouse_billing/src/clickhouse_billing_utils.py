"""
Utils module for ClickHouse Billing
"""
import json
import yaml
from dataclasses import dataclass
from os import environ as env
from pathlib import Path
from requests.auth import HTTPBasicAuth
import requests
from typing import Dict, List


@dataclass
class Config:
    """Configuration class loaded from YAML file."""

    base_url: str
    encoding: str
    schema_name: str
    backfill_hours: int
    overlapping_hours: int
    endpoints: List[Dict[str, str]]
    organizations: Dict[str, Dict[str, str]]
    encoding: str = "utf-8"

    @classmethod
    def from_yaml(cls, config_path: str = "config.yaml") -> "Config":
        """Load configuration from YAML file."""
        config_file = Path(config_path)

        if not config_file.exists():
            raise FileNotFoundError(f"Configuration file not found: {config_path}")

        try:
            with open(config_file, "r", encoding=cls.encoding) as file:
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

    def get_response(self, url: str, environment: str) -> requests.Response:
        """Get response from the server with basic authentication."""

        # Get credentials - fail fast if missing
        username = env.get(f"CLICKHOUSE_BILLING_KEY_ID_{environment.upper()}")
        password = env.get(f"CLICKHOUSE_BILLING_API_KEY_{environment.upper()}")
        print(F"username: {username}, password: {password}")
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
