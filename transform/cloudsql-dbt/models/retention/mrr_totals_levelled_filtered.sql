with base as (
	SELECT * FROM {{ref('mrr_totals_levelled')}}
	WHERE mrr_12mo_ago is not null
)

SELECT *
FROM base