

select count(*)
from (

    select
        id

    from "eburke_scratch"."dim_leadsource"
    where id is not null
    group by id
    having count(*) > 1

) validation_errors

