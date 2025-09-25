WITH absence_source AS (

    SELECT *
    --FROM prep.workday.blended_absence_source
    FROM {{ ref('blended_absence_source') }}

),

dim_date  AS (

    SELECT *
    --FROM prod.common.dim_date
    FROM {{ ref('dim_date') }}

),

team_member_history AS (

    SELECT *
    --FROM prod.common_prep.prep_team_member_history
    FROM {{ ref('prep_team_member_history') }}

)

SELECT 
    team_member_history.employee_id,
    team_member_history.hire_date,
    team_member_history.last_date,  
    dim_date.date_actual,
    IFF(absence_source.employee_id IS NULL, FALSE, TRUE)::BOOLEAN        AS is_time_off_date,
    CASE                                                                          
        WHEN is_time_off_date = FALSE 
            THEN 'No Time Off'
        WHEN absence_source.time_off_type IS NULL
            THEN 'Unspecified Absence Type'
    ELSE absence_source.time_off_type
    END                                                                  AS time_off_type,    
    COALESCE(absence_source.time_off_reason,'')                          AS time_off_reason,
    COALESCE(absence_source.hours_taken,0)                               AS hours_taken, 
    absence_source.scheduled_work_hours,
    COALESCE(absence_source.time_off_day_percent,0)                      AS time_off_day_percent
FROM team_member_history
LEFT JOIN dim_date
    ON dim_date.date_actual BETWEEN team_member_history.hire_date
        AND team_member_history.last_date
LEFT JOIN absence_source
    ON team_member_history.employee_id = absence_source.employee_id
        AND dim_date.date_actual = absence_source.time_off_date         
ORDER BY 
    team_member_history.employee_id,
    dim_date.date_actual DESC