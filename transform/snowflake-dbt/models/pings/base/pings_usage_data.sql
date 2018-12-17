WITH source as (

    SELECT *
    FROM raw.version_db.usage_data
)

SELECT *
FROM source
WHERE uuid IS NOT NULL