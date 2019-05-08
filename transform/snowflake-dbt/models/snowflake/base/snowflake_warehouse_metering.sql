WITH source AS (

	SELECT *
	FROM SNOWFLAKE.account_usage.warehouse_metering_history


), renamed AS (

    SELECT
        warehouse_id,
        warehouse_name,
        start_time,
        end_time,
        credits_used
    FROM source

)

SELECT *
FROM renamed