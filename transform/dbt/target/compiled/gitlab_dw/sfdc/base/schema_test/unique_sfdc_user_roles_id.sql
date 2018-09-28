

select count(*)
from (

    select
        id

    from "eburke_scratch"."sfdc_user_roles"
    where id is not null
    group by id
    having count(*) > 1

) validation_errors

