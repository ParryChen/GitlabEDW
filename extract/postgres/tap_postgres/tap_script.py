# Set the python path
import os
import sys

sys.path.append(os.path.join(os.path.dirname(__file__), os.path.pardir))

import logging
from fire import Fire
from main import main


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    logging.getLogger("snowflake.connector.cursor").disabled = True
    Fire({"tap": main})
