SELECT *
FROM {{ source('zuora_api_sandbox', 'prepaidbalance') }}