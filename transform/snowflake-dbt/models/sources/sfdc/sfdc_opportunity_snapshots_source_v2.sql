{{
  config(
    tags=['six_hourly']
  )
}}

WITH source AS (

  SELECT *
  FROM {{ ref('sfdc_opportunity_snapshots') }}

),

renamed AS (

  SELECT
    id::VARCHAR                                                        AS opportunity_id,
    accountid::VARCHAR                                                 AS account_id,
    closedate::TIMESTAMP                                               AS close_date,
    order_type_test__c::VARCHAR                                        AS order_type_stamped,
    opportunity_category__c::VARCHAR                                   AS opportunity_category,
    stagename::VARCHAR                                                 AS stage_name,
    user_segment_o__c::VARCHAR                                         AS user_segment,
    COALESCE(net_iacv__c::FLOAT, 0)                                    AS net_incremental_acv,
    COALESCE(incremental_acv__c::FLOAT, 0)                             AS incremental_acv,
    COALESCE(arr_net__c::FLOAT, 0)                                     AS net_arr,
    dbt_valid_from::TIMESTAMP                                          AS dbt_valid_from,
    COALESCE(dbt_valid_to, {{ var('tomorrow') }})::TIMESTAMP AS dbt_valid_to
  FROM source
)

SELECT *
FROM renamed
