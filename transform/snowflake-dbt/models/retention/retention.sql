with list as (
select subscription_name_slugify as original_sub, c.value::string as subscriptions_in_lineage, dateadd('year', 1, mrr_month) as retention_point
FROM {{ref('mrr_totals_levelled')}},
lateral flatten(input =>split(lineage, ',')) C
GROUP BY 1, 2, 3
)
SELECT *--retention_point, subscriptions_in_lineage, subs.mrr
FROM list
Inner JOIN {{ref('mrr_totals_levelled')}} as subs
ON retention_point=mrr_month
AND subscriptions_in_lineage= subscription_name_slugify