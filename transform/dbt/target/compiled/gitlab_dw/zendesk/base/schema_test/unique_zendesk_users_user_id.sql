

select count(*)
from (

    select
        user_id

    from "eburke_scratch"."zendesk_users"
    where user_id is not null
    group by user_id
    having count(*) > 1

) validation_errors

