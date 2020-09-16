{{ config({
    "tags": ["tdf","common", "mrr"]
    })
}}

{{ model_column_sum_min(
    'fct_mrr',
    'mrr',
    317752643
) }}
