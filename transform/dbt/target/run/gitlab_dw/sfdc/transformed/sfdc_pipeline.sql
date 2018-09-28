create  table
    "eburke_scratch"."sfdc_pipeline__dbt_tmp"
  as (
    with sfdc_opportunity as (

  SELECT *
  FROM "eburke_scratch"."sfdc_opportunity_xf"
)

SELECT sales_type,
       stage_name,
       close_date,
       owner,
       opportunity_name,
       SUM(forecasted_iacv) AS forecasted_iacv,
       COUNT(*) AS opps

FROM sfdc_opportunity 

WHERE close_date >= DATE_TRUNC('month',CURRENT_DATE)
AND   sales_type != 'Reseller'
AND   stage_name IN ('0-Pending Acceptance','1-Discovery','2-Scoping',
                    '3-Technical Evaluation','4-Proposal','5-Negotiating',
                    '6-Awaiting Signature')
AND   (is_deleted IS FALSE)

GROUP BY 1, 2, 3, 4, 5
  );