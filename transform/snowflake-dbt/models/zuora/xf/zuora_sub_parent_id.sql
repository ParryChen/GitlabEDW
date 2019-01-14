-- depends_on: {{ ref('zuora_subscription_xf') }}


with companies_with_top_parent_id as (

{{parent_details(
      table = "{{ref('zuora_subscription_xf')}}",
      entity_id_column_name = "original_id",
      parent_id_column_name = "previous_subscription_id",
)}}

)

SELECT *
FROM companies_with_top_parent_id
GROUP BY 1, 2, 3, 4