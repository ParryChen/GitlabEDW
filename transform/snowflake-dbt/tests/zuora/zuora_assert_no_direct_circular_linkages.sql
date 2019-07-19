--no direct circular subscriptions

with base as (

  SELECT
    subscription_name_slugify,
    c.value::string as zuora_renewal_subscription_name_slugify
  from {{ref('zuora_subscription_intermediate')}},
  lateral flatten(input =>split(zuora_renewal_subscription_name_slugify, ',')) C
  WHERE c.index != 0

)

SELECT *
FROM base
WHERE subscription_name_slugify = zuora_renewal_subscription_name_slugify
