{{ config(materialized='view') }}

SELECT *
FROM {{ ref('contract_creative_id_source') }}