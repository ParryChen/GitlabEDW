-- depends_on: {{ ref('zuora_subscription_intermediate') }}


with subs_with_top_parent_id as (

{{parent_details(
      table = "{{ref('zuora_subscription_intermediate')}}",
      entity_id_column_name = "subscription_name_slugify",
      parent_id_column_name = "parent_subscription_slug",
)}}

)

SELECT *
FROM subs_with_top_parent_id
GROUP BY 1, 2, 3, 4
