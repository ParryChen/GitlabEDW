

select count(*)
from (

    select
        ebr_id

    from "eburke_scratch"."sfdc_executive_business_review"
    where ebr_id is not null
    group by ebr_id
    having count(*) > 1

) validation_errors

