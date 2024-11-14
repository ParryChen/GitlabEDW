from logging import basicConfig

import pandas as pd
from fire import Fire
import sys
from utils import Utils
from internal_events_namespace_metrics import InternalEventsNamespaceMetrics
import yaml
from engine_factory import EngineFactory

class InternalEventsFilterUpload():
    def __init__(self):
        self.util = Utils()
        self.metrics_type = "internal_events_namespace_metrics"
        self.internal_events = InternalEventsNamespaceMetrics()
        self.engine_factory = EngineFactory()

    def get_metrics(self) -> dict:
        metrics_raw = self.util.get_response(url=self.internal_events.url)
        metrics_prepared = yaml.safe_load(metrics_raw.text)
        metrics_prepared = self.internal_events.filter_metrics(metrics=metrics_prepared)

        return metrics_prepared

    def extract_filter_keys(self, metrics: list) -> list:
        """Extract filter keys from metrics events."""
        filter_keys = []
        for metric in metrics:
            for event in metric.get("events", []):
                if event.get("filter"):
                    filter_keys.extend(event.get("filter").items())
        return list(set(filter_keys))

    def list_to_dataframe(self, data:list)->pd.DataFrame:
        return pd.DataFrame(data, columns=['PROPERTY_NAME', "FILTER_NAME"])


    def upload(self, data:list) -> None:
        connection = self.engine_factory.connect()
        self.engine_factory.upload_to_snowflake(connection, data=self.list_to_dataframe(data))
        connection.close()
        self.engine_factory.dispose()


    def run(self):
        metrics = self.get_metrics()
        filter_keys = self.extract_filter_keys(metrics=metrics)
        self.upload(data=filter_keys)

if __name__ == "__main__":
    basicConfig(stream=sys.stdout, level=20)
    Fire(InternalEventsFilterUpload)

