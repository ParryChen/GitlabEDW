{{ config(materialized='view') }}

SELECT *
FROM {{ ref('contract_source') }}