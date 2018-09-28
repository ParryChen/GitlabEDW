

select count(*)
from (

    select
        sales_quota_id

    from "eburke_scratch"."historical_sales_quota_xf"
    where sales_quota_id is not null
    group by sales_quota_id
    having count(*) > 1

) validation_errors

