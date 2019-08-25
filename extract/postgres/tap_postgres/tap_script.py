import logging
import os
import sys
from fire import Fire
from main import main

# Set the python path
sys.path.append(os.path.join(os.path.dirname(__file__), os.path.pardir))


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    logging.getLogger("snowflake.connector.cursor").disabled = True
    Fire({"tap": main})
