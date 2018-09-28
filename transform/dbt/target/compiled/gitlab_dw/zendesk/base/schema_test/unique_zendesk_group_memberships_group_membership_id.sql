

select count(*)
from (

    select
        group_membership_id

    from "eburke_scratch"."zendesk_group_memberships"
    where group_membership_id is not null
    group by group_membership_id
    having count(*) > 1

) validation_errors

