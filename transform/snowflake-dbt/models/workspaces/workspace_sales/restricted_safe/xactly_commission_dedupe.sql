WITH source AS (

  SELECT {{ hash_sensitive_columns('xactly_commission_source') }}
  FROM {{ ref('xactly_commission_source') }}

),

deduped_source AS (

  SELECT
    *,
    ROW_NUMBER() OVER(
      PARTITION BY
        order_code, position_id, earning_group_id, rule_id
      ORDER BY modified_date DESC
    ) AS row_number
  FROM source

)

SELECT *
FROM deduped_source
WHERE row_number = 1
