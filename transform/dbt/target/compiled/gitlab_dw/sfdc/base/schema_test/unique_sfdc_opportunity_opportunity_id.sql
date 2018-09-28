

select count(*)
from (

    select
        opportunity_id

    from "eburke_scratch"."sfdc_opportunity"
    where opportunity_id is not null
    group by opportunity_id
    having count(*) > 1

) validation_errors

