WITH source AS (

    SELECT *
    FROM {{ source('sheetload', 'marketing_kpi_benchmarks') }}

), renamed AS (

    SELECT
       goal_date::DATE       AS goal_date,
       mql_goal::FLOAT       AS mql_goal,
       netnewopp_goal::FLOAT AS net_new_opp_goal
    FROM source

)

SELECT *
FROM renamed
