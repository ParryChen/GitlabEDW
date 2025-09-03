with gitlab_issue_data AS (

  SELECT *
  FROM PROD.RESTRICTED_SAFE_COMMON_MART_PRODUCT.RPT_USER_REQUEST_ISSUE_EPIC
)
,


final AS (

  SELECT 
    issue_id,
    issue_epic_title,
    issue_epic_url,
    issue_status,
    issue_epic_type,
    milestone_title,
    product_group,
    product_stage,
    product_category,
    zendesk_ticket_id_array,
    upvote_count
    
    
    
  FROM gitlab_issue_data 

)
SELECT *
FROM final