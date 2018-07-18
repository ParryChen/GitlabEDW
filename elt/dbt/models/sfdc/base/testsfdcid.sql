with originals as (
    select
    crmid as original_id
    from zuora.account
    where length(crmid) = 15
)



SELECT
    {{ gitlab_dw.sfdc_id_15_to_18(original_id) }},
    original_id
from originals