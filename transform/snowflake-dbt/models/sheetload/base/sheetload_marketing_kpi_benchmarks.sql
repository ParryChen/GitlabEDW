WITH source AS (

    SELECT *
    FROM {{ source('sheetload', 'marketing_kpi_benchmarks') }}

), renamed AS (

    SELECT
       goal_date::DATE as goal_date,
       mql_goal::REAL as mql_goal,
       netnewopp_goal::REAL as net_new_opp_goal
    FROM source

)

SELECT *
FROM renamed
