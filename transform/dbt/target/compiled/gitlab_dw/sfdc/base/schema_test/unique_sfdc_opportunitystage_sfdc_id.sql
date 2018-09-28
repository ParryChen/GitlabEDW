

select count(*)
from (

    select
        sfdc_id

    from "eburke_scratch"."sfdc_opportunitystage"
    where sfdc_id is not null
    group by sfdc_id
    having count(*) > 1

) validation_errors

