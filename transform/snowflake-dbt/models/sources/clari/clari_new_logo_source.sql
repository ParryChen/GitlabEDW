{{ config(
    materialized="incremental",
    unique_key="field_id"
    )
}}

WITH
source AS (
  SELECT * FROM
    {{ source('clari', 'new_logo') }}
),

intermediate AS (
  SELECT
    jsontext['api_forecast_id'] AS forecast_id,
    d.value,
    source.uploaded_at
  FROM
    source,
    LATERAL FLATTEN(input => jsontext['data']['entries']) AS d

  {% if is_incremental() %}
    WHERE source.uploaded_at > (SELECT MAX(t.uploaded_at) FROM {{ this }} AS t)
  {% endif %}
),

parsed AS (
  SELECT
    forecast_id,

    -- foreign keys
    REPLACE(value['timePeriodId'], '_', '-')::VARCHAR          AS fiscal_quarter,
    -- add fiscal_quarter to unique key: can be dup timeFrameId across quarters
    CONCAT(value['timeFrameId']::VARCHAR, '_', fiscal_quarter) AS time_frame_id,
    value["userId"]::varchar user_id,
    value["fieldId"]::varchar field_id,
    CONCAT_WS(' | ', time_frame_id, user_id, field_id)         AS entries_id,

    -- logical info
    value["forecastValue"]::varchar forecast_value,
    value["isUpdated"]::varchar is_updated,
    value["updatedBy"]::varchar updated_by,
    TO_TIMESTAMP(value['updatedOn']::INT / 1000)               AS updated_on,

    -- metadata
    uploaded_at
  FROM
    intermediate

  -- remove dups in case of overlapping data from daily/quarter loads
  QUALIFY
    ROW_NUMBER() OVER (
      PARTITION BY
        entries_id
      ORDER BY
        uploaded_at DESC
    ) = 1
  ORDER BY entries_id
)

SELECT *
FROM
  parsed
