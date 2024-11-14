"""
Module to upload data to the internal_events_namespace_filter_keys table.
"""

import sys
from logging import basicConfig, info

import pandas as pd
import yaml
from fire import Fire

from engine_factory import EngineFactory
from internal_events_namespace_metrics import InternalEventsNamespaceMetrics
from utils import Utils


class InternalEventsFilterUpload:
    """
    Class to upload the data to the internal_events_namespace_filter_keys table.
    """

    def __init__(self):
        self.util = Utils()
        self.metrics_type = "internal_events_namespace_metrics"
        self.table_name = "internal_events_namespace_filter_keys"
        self.internal_events = InternalEventsNamespaceMetrics()
        self.engine_factory = EngineFactory()

    def get_metrics(self) -> dict:
        """
        1. Get metrics definition from API
        2. Transform YML to JSON
        3. Transform JSON to SQL
        """
        info("...Start get_metrics")
        metrics_raw = self.util.get_response(url=self.internal_events.url)
        metrics_prepared = yaml.safe_load(metrics_raw.text)
        metrics_prepared = self.internal_events.filter_metrics(metrics=metrics_prepared)
        info("...End get_metrics")

        return metrics_prepared

    def extract_filter_keys(self, metrics: list) -> list:
        """
        Extract filter keys from metrics events.

        Args:
            metrics (list): List of metric dictionaries containing events

        Returns:
            list: Unique list of tuples containing (property_name, filter_name)
        """
        filter_keys = set()

        for metric in metrics:
            events = metric.get("events", [])
            for event in events:
                filter_dict = event.get("filter")
                if filter_dict:
                    filter_items = (
                        (str(key), str(value)) for key, value in filter_dict.items()
                    )
                    filter_keys.update(filter_items)

        return list(filter_keys)

    def list_to_dataframe(self, data: list) -> pd.DataFrame:
        """
        Convert list to dataframe
        Input: [1,2]
        output df([1,2)]
        """
        return pd.DataFrame(data, columns=["PROPERTY_NAME", "FILTER_NAME"])

    def upload(self, data: list) -> None:
        """
        1. Generate connection
        2. Upload data to internal_events_namespace_filter_keys table
        3. Close connection
        """
        info("...Start uploading data")
        connection = self.engine_factory.connect()
        self.engine_factory.upload_to_snowflake(
            table_name=self.table_name, data=self.list_to_dataframe(data)
        )
        connection.close()
        self.engine_factory.dispose()
        info("...End uploading data")

    def run(self):
        """
        1. Extract metrics from API
        2. Extract filter keys from metrics
        3. Upload data to internal_events_namespace_filter_keys table
        """
        info("Start processing")
        metrics = self.get_metrics()
        filter_keys = self.extract_filter_keys(metrics=metrics)
        for f in filter_keys:
            print(f)
        # self.upload(data=filter_keys)
        info("Start processing")


if __name__ == "__main__":
    basicConfig(stream=sys.stdout, level=20)
    Fire(InternalEventsFilterUpload)
