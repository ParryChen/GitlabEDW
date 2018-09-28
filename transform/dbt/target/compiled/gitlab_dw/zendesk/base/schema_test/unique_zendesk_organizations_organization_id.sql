

select count(*)
from (

    select
        organization_id

    from "eburke_scratch"."zendesk_organizations"
    where organization_id is not null
    group by organization_id
    having count(*) > 1

) validation_errors

