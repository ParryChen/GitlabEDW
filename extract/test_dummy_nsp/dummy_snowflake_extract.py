#!/usr/bin/env python3

import logging
import os
import sys
from datetime import datetime, timedelta

import snowflake.connector


def get_snowflake_connection():
    """
    Establish connection to Snowflake using environment variables
    """
    try:
        conn = snowflake.connector.connect(
            user=os.environ["SNOWFLAKE_LOAD_USER"],
            password=os.environ["SNOWFLAKE_LOAD_PASSWORD"],
            account=os.environ["SNOWFLAKE_ACCOUNT"],
            warehouse=os.environ["SNOWFLAKE_LOAD_WAREHOUSE"],
            database="PROD",
            role=os.environ.get("SNOWFLAKE_LOAD_ROLE", "LOADER"),
        )
        logging.info("Successfully connected to Snowflake")
        return conn
    except Exception as e:
        logging.error(f"Failed to connect to Snowflake: {str(e)}")
        sys.exit(1)


def query_test():
    """
    Query user activity metrics from Snowflake
    """
    logging.info("Starting user metrics extraction...")

    conn = get_snowflake_connection()
    cursor = conn.cursor()

    try:
        query = """
            SELECT 
                top 1 id
            FROM TAP_POSTGRES.GITLAB_DB_MEMBER_ROLES;
        """

        logging.info("Executing user metrics query...")
        cursor.execute(query)
        results = cursor.fetchall()

        logging.info(f"Query returned {len(results)} rows")
        for row in results:
            logging.info(f"Date: {row[0]}")

        logging.info("Extraction completed successfully")

    except Exception as e:
        logging.error(f"Error executing user metrics query: {str(e)}")
        raise
    finally:
        cursor.close()
        conn.close()


def main():
    """
    Main function to handle command line arguments and execute appropriate function
    """
    logging.basicConfig(
        level=logging.INFO, format="%(asctime)s - %(levelname)s - %(message)s"
    )

    query_test()


if __name__ == "__main__":
    main()
