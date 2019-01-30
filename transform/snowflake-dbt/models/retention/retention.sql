with list as (
select subscription_name_slugify as original_sub, c.value::string as subscriptions_in_lineage, dateadd('year', 1, mrr_month) as future_point
FROM {{ref('mrr_totals_levelled')}},
lateral flatten(input =>split(lineage, ',')) C
)
SELECT *
FROM list
INNER JOIN {{ref('mrr_totals_levelled')}}
ON future_point=mrr_month
AND subscriptions_in_lineage= subscription_name_slugify