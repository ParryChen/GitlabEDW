{{ config({
    "tags": ["tdf","common", "mrr"]
    })
}}

{{ model_column_sum_min(
    'fct_mrr',
    'mrr',
    73085387,
    "DATE_ID > '20190101' and DATE_ID <= '20200101'"
) }}
