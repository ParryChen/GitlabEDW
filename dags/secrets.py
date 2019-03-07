# Postgres Secrets
PG_USERNAME = Secret(
        "env", "PG_USERNAME", "airflow", "PG_USERNAME"
)
PG_ADDRESS = Secret(
        "env", "PG_ADDRESS", "airflow", "PG_ADDRESS"
)
PG_PASSWORD = Secret(
        "env", "PG_PASSWORD", "airflow", "PG_PASSWORD"
)
PG_DATABASE = Secret(
        "env", "PG_DATABASE", "airflow", "PG_DATABASE"
)

# SFDC Secrets
SFDC_PASSWORD = Secret(
        "env", "SFDC_PASSWORD", "airflow", "SFDC_PASSWORD"
)
SFDC_SECURITY_TOKEN = Secret(
        "env", "SFDC_SECURITY_TOKEN", "airflow", "SFDC_SECURITY_TOKEN"
)
SFDC_USERNAME = Secret(
        "env", "SFDC_USERNAME", "airflow", "SFDC_USERNAME"
)

# Snowflake Secrets
SNOWFLAKE_ACCOUNT = Secret(
        "env", "SNOWFLAKE_ACCOUNT", "airflow", "SNOWFLAKE_ACCOUNT"
)
SNOWFLAKE_LOAD_PASSWORD = Secret(
    "env", "SNOWFLAKE_LOAD_PASSWORD", "airflow", "SNOWFLAKE_LOAD_PASSWORD"
)
SNOWFLAKE_LOAD_USER = Secret(
    "env", "SNOWFLAKE_LOAD_USER", "airflow", "SNOWFLAKE_LOAD_USER"
)
SNOWFLAKE_PASSWORD = Secret(
    "env", "SNOWFLAKE_PASSWORD", "airflow", "SNOWFLAKE_PASSWORD"
)
SNOWFLAKE_TRANSFORM_ROLE = Secret(
    "env", "SNOWFLAKE_TRANSFORM_ROLE", "airflow", "SNOWFLAKE_TRANSFORM_ROLE"
)
SNOWFLAKE_TRANSFORM_SCHEMA = Secret(
    "env", "SNOWFLAKE_TRANSFORM_SCHEMA", "airflow", "SNOWFLAKE_TRANSFORM_SCHEMA"
)
SNOWFLAKE_TRANSFORM_USER = Secret(
    "env", "SNOWFLAKE_TRANSFORM_USER", "airflow", "SNOWFLAKE_TRANSFORM_USER"
)
SNOWFLAKE_TRANSFORM_WAREHOUSE = Secret(
    "env", "SNOWFLAKE_TRANSFORM_WAREHOUSE", "airflow", "SNOWFLAKE_TRANSFORM_WAREHOUSE"
)
SNOWFLAKE_USER = Secret(
        "env", "SNOWFLAKE_USER", "airflow", "SNOWFLAKE_USER"
)
