

select count(*)
from (

    select
        organization_membership_id

    from "eburke_scratch"."zendesk_organization_memberships"
    where organization_membership_id is not null
    group by organization_membership_id
    having count(*) > 1

) validation_errors

