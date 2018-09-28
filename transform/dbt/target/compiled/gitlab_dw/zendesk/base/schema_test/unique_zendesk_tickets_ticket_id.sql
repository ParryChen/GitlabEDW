

select count(*)
from (

    select
        ticket_id

    from "eburke_scratch"."zendesk_tickets"
    where ticket_id is not null
    group by ticket_id
    having count(*) > 1

) validation_errors

