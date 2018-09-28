

select count(*)
from (

    select
        region_quota_id

    from "eburke_scratch"."historical_regional_quota_xf"
    where region_quota_id is not null
    group by region_quota_id
    having count(*) > 1

) validation_errors

