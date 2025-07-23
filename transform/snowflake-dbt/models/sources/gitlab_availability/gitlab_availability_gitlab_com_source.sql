{{ config(
    materialized="table"
    )
}}

WITH
gitlab_com AS (
  SELECT *
    from {{ source('gitlab_availability', 'gitlab_com') }}
)

select
(REPLACE(availability_percentage, '%', '')::NUMBER / 100)::NUMBER(5,4) AS availability_percentage,
AVAILABILITY_DATE::date as AVAILABILITY_DATE,
case when tenant='global' then 'gitlab.com' else tenant end as tenant,
DATETIME_RECORDED::timestamp as datetime_recorded_s3,
UPLOADED_AT::timestamp as uploaded_at
from gitlab_com
