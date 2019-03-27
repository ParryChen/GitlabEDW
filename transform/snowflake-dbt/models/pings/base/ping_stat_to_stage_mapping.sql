-- mapping originally done here: https://docs.google.com/spreadsheets/d/1_MOl7KFrfe95lTiaMS1Q5MfmL6pvoy6TsSiWo5XnG8E/edit#gid=0
-- This file is loaded through dbt seed, your local runs will break unless you run dbt seed first.

WITH source as (

    SELECT *
    FROM {{ this.schema }}.ping_metrics_to_stage_mapping_data
)

select * from source