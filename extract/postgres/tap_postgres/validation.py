import logging
import os
import sys
from time import time
from typing import Dict, List, Generator, Any, Tuple
import yaml

from fire import Fire
from gitlabdata.orchestration_utils import snowflake_engine_factory
import pandas as pd
import sqlalchemy
from sqlalchemy import create_engine
from sqlalchemy.engine.base import Engine


SCHEMA = "tap_postgres"


def get_source_count() -> None:
    """
    Compare row_counts in the warehouse (latest run).
    """

    return
