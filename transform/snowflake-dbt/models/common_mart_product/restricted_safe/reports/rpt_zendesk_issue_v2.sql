with common_issue_data AS (

  SELECT *
  FROM PROD.COMMON.DIM_ISSUE
)
,


final AS (
/*This will be joined on the issue ID to pull Severity & Priority fields*/
  SELECT 
    issue_id,
    issue_title,
    issue_url,
    issue_state,
    issue_type,
    severity,
    priority
      
  FROM common_issue_data 

)
SELECT *
FROM final