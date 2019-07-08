{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source AS (

    SELECT *
    FROM {{ source('team_yaml', 'team_yaml') }}
    ORDER BY uploaded_at DESC
    LIMIT 1

), intermediate AS (

      SELECT d.value AS data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), OUTER => TRUE) d

), renamed AS (

      SELECT
            data_by_row['country']::varchar                             AS country,
            data_by_row['departments']::varchar                         AS departments,
            data_by_row['gitlab']::varchar                              AS gitlab_username,
            data_by_row['locality']::varchar                            AS locality,
            data_by_row['location_factor']::float                       AS location_factor,
            data_by_row['name']::varchar                                AS name,
            data_by_row['projects']::varchar                            AS projects,
            data_by_row['reports_to']::varchar                          AS reports_to,
            data_by_row['role']::varchar                                AS gitlab_role,
            data_by_row['slug']::varchar                                AS yaml_slug,
            date_trunc('day',data_by_row['start_date']::date)::date     AS start_date,
            data_by_row['story']::varchar                               AS story,
            data_by_row['twitter']::varchar                             AS twitter_handle,
            data_by_row['type']::varchar                                AS type
      FROM intermediate

)

SELECT *
FROM renamed