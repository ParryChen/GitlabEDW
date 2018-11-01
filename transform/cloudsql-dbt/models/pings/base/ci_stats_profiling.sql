{{
  config({
    "materialized": "table",
    "post-hook": [
      create_index(this, "id"),
      create_index(this, "branch"),
      create_index(this, "commit"),
      create_index(this, "updated_at")
    ]
  })
}}

WITH source as (

    SELECT *
    FROM ci_stats.spec_profiling_results
)

SELECT *
FROM source

