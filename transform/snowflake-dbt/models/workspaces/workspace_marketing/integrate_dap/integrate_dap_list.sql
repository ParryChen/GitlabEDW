{{ config(materialized='view') }}

SELECT *
FROM {{ ref('list_source') }}