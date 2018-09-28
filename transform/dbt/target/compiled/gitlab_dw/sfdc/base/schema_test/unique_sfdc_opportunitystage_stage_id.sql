

select count(*)
from (

    select
        stage_id

    from "eburke_scratch"."sfdc_opportunitystage"
    where stage_id is not null
    group by stage_id
    having count(*) > 1

) validation_errors

