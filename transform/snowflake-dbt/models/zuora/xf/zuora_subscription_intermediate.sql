WITH zuora_subscription AS (

    SELECT *,
        row_number() OVER (PARTITION BY subscription_name, version
              ORDER BY updated_date DESC) AS sub_row
    FROM {{ ref('zuora_subscription') }}
     /*
      The partition deduplicates the subscriptions when there are
      more than one version at the same time.
      See account_id = '2c92a0fc55a0dc530155c01a026806bd' for
      an example.
     */

), zuora_subs_fixed AS (

    SELECT * 
    FROM zuora_subscription
    WHERE subscription_status IN ('Active', 'Cancelled')

)

SELECT zuora_subs_fixed.*,

      --coalesce(parent_subscription_slug, )  AS subscription_slug_for_counting,
      -- Dates
      date_trunc('month', zuora_subs_fixed.subscription_start_date)::date         AS subscription_start_month,
      dateadd('month', -1, zuora_subs_fixed.subscription_end_date)::date          AS subscription_end_month

      -- This properly links a subscription to its renewal so that future subscriptions inherit the proper cohorts.

FROM zuora_subs_fixed
WHERE zuora_subs_fixed.sub_row = 1 

