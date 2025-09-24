SELECT *
FROM {{ source('zuora_query_api_sandbox', 'prepaidbalance') }}