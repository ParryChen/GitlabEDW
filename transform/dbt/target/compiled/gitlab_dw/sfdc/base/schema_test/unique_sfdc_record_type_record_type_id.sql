

select count(*)
from (

    select
        record_type_id

    from "eburke_scratch"."sfdc_record_type"
    where record_type_id is not null
    group by record_type_id
    having count(*) > 1

) validation_errors

