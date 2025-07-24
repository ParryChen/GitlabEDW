{{ config(
    materialized="table"
    )
}}

with regular as (
select
-- udpate varchar to number
(REPLACE(availability_percentage, '%', '')::NUMBER / 100)::NUMBER(5,4) AS availability_percentage,
AVAILABILITY_DATE,
tenant,
DATETIME_RECORDED,
UPLOADED_AT,
's3' as data_source
from {{ source('gitlab_availability', 'gitlab_com') }}
),
static as (
  select
 availability_percentage,
availability_date,
tenant,
  null as DATETIME_RECORDED, null as uploaded_at, 'static' as data_source
  from {{ source('gitlab_availability_static', 'gitlab_com') }}
),

unioned as (
  select *
  from static
  union all
  select *
  from regular
),

unioned_renamed as (
select availability_percentage,
availability_date,
case when tenant='global' then 'gitlab.com' else tenant end as tenant,
DATETIME_RECORDED,
UPLOADED_AT,
data_source
from unioned
)

select *
from unioned_renamed
