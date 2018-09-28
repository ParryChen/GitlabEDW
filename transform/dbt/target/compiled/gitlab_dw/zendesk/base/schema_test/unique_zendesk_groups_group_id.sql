

select count(*)
from (

    select
        group_id

    from "eburke_scratch"."zendesk_groups"
    where group_id is not null
    group by group_id
    having count(*) > 1

) validation_errors

