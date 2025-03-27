{{ simple_cte([
    ('mart_crm_opportunity','mart_crm_opportunity'),
    ('mart_crm_opportunity_daily_snapshot','mart_crm_opportunity_daily_snapshot'),
    ('mart_crm_account','mart_crm_account'),
    ('dim_date','dim_date')
]) }},
-- calculate what would be a base prospect in fy25
with fy25_base_prospects AS (

  SELECT *
  FROM mart_crm_opportunity_daily mart_crm_account
  ON mart_crm_opportunity_daily_snapshot.

)

-- calculate the base prospect report segment for live data

-- calculate the base prospect report segment for snapshot data