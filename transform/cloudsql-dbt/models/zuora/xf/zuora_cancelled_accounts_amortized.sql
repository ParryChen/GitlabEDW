with root as (
	SELECT *
	FROM {{ref('zuora_base_mrr_amortized')}}
), maxed as (
    SELECT null::varchar as unique_key,
           account_number,
           subscription_name,
           subscription_name_slugify,
           subscription_slug_for_counting,
           null::varchar as rate_plan_name,
           null::varchar as rate_plan_charge_name,
           0::float as mrr,
           max(mrr_month) as mrr_month,
           null::date as sub_start_month,
           null::date as sub_end_month,
           null::date as effective_start_month,
           null::date as effective_end_month,
           null::date as effective_start_date,
           null::date as effective_end_date,
           null::date as cohort_month,
           null::date as cohort_quarter,
           null::varchar as unit_of_measure,
           null::float as quantity
    FROM root
    GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 14, 15, 16, 17, 18
), filtered as (
	SELECT *
	FROM maxed
	WHERE mrr_month < CURRENT_DATE
), unioned as (
  {% for i in range(1, 13) %}
	SELECT unique_key,
	       account_number,
	       subscription_name,
	       subscription_name_slugify,
	       subscription_slug_for_counting,
	       rate_plan_name,
	       rate_plan_charge_name,
	       mrr,
	       (mrr_month + INTERVAL '{{ i }} month')::date as mrr_month,
	       sub_start_month,
	       sub_end_month,
	       effective_start_month,
	       effective_end_month,
	       effective_start_date,
	       effective_end_date,
	       cohort_month,
	       cohort_quarter,
	       unit_of_measure,
	       quantity
	FROM filtered
    {% if not loop.last %}UNION ALL{% endif %}
  {% endfor %}
)
SELECT *
FROM unioned