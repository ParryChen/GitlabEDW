
--list of issues with corresponding comments
WITH user_epics AS (

SELECT issue_id AS issue_id,
       --MAX(dim_crm_account_id) AS dim_crm_account_id,
       MAX(epic_id) AS epic_id,
       MAX(issue_epic_url) AS issue_epic_url,
       MAX(issue_epic_title) AS issue_epic_title,
       COUNT(DISTINCT(crm_account_name)) AS customer_cnt,
       MAX(upvote_count) AS upvote_count,
       MAX(crm_account_arr) AS crm_account_arr,
       MAX(product_group) AS product_group,
       MAX(product_category) AS product_category,
       MAX(product_stage) AS product_stage,
       MAX(issue_epic_created_date) AS issue_epic_created_date
    FROM PROD.RESTRICTED_SAFE_COMMON_MART_PRODUCT.RPT_USER_REQUEST_CRM_ACCOUNT_ISSUE_EPIC
    GROUP BY issue_id

), internal_issues AS (

SELECT issue_id AS issue_id,
       MAX(issue_iid) AS issue_iid,
       MAX(state) AS state,
       MAX(issue_created_at) AS issue_created_at,
       MAX(issue_closed_at) AS issue_closed_at,
       MAX(issue_updated_at) AS issue_updated_at,
       MAX(issue_description) AS issue_description
     /*  SUM(CASE WHEN labels LIKE '%quality%' THEN 1 ELSE 0 END) AS is_label_quality,
       SUM(CASE WHEN labels LIKE '%section::dev%' THEN 1 ELSE 0 END) AS is_label_section_dev --example of label features, tbd*/
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_ISSUES
    WHERE internal_issues.is_part_of_product = TRUE
    AND author_id NOT IN (2741139, 1786152)
    AND author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    GROUP BY issue_id

), internal_notes_updated_issue_level AS ( --to mark issues that were recently updated with comments

SELECT DISTINCT(noteable_id) AS noteable_id
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_NOTES
    WHERE noteable_type = 'Issue'
    AND system = FALSE
    AND NOT ( LEFT(internal_notes.note, 3) = ':x:' OR
              LEFT(internal_notes.note, 3) = '###' OR
              LEFT(internal_notes.note, 4) = '<!--'
            )
    AND
    (note_created_at >= DATEADD('{period_type}', -'{lookback_period}', '{created_dt}'::DATE)
    OR
    note_updated_at >= DATEADD('{period_type}', -'{lookback_period}', '{updated_dt}'::DATE)
    )
     AND note_author_id NOT IN (2741139, 1786152)  -- bots for overdue issues and adding labels
     AND note_author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    AND note NOT LIKE '%This message was generated automatically%' --removes approx 300 comments
 
),  internal_notes_alltime_comment_level AS (

SELECT noteable_id AS noteable_id,
       note_id AS note_id,
       MAX(note) AS comment_content,
       MAX(note_created_at) AS note_created_at,
       MAX(note_updated_at) AS note_updated_at
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_NOTES
    WHERE noteable_type = 'Issue'
    AND system = FALSE
    AND NOT ( LEFT(note, 3) = ':x:' OR
              LEFT(note, 3) = '###' OR
              LEFT(note, 4) = '<!--'
            )
     AND note_author_id NOT IN (2741139, 1786152)  -- bots for overdue issues and adding labels
     AND note_author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    AND note NOT LIKE '%This message was generated automatically%' --removes approx 300 comments
GROUP BY noteable_id, note_id

 ), sentiment_scores AS (

  SELECT  

      issue_id AS issue_id, 
      sentiment AS sentiment,
      sentiment_score AS sentiment_score, 
      sentiment_summary AS sentiment_summary,
      score_date AS score_date 
  FROM PROD.workspace_data_science.internal_issues_with_sentiment_scores
)

--final features

SELECT DISTINCT

    sentiment.issue_id AS issue_id,
    sentiment.sentiment as sentiment,
    sentiment.sentiment_scores as sentiment_scores,
    sentiment.sentiment_summary as sentiment_summary,
    sentiment.score_date as score_date,
    issues.issue_iid AS issue_iid,
    epics.issue_epic_title AS issue_epic_title,
    epics.issue_epic_url AS issue_epic_url,
    issues.issue_description AS issue_description,
    issues.state AS issue_state,
    issues.issue_created_at AS issue_create_date,
    issues.issue_closed_at AS issue_closed_date,
    issues.issue_updated_at AS issue_updated_at,
    notes_alltime.note_created_at AS comment_created_at,
    notes_alltime.note_updated_at AS comment_updated_at,
    DATEDIFF(days, issues.issue_created_at, '{reference_dt}'::DATE) AS days_since_created,
    DATEDIFF(days, issues.issue_closed_at, '{reference_dt}'::DATE) AS days_since_closed,
    DATEDIFF(days, issues.issue_updated_at, '{reference_dt}'::DATE) AS days_since_updated,
    epics.product_category AS product_area,
    epics.product_group AS product_group,
    epics.customer_cnt AS customer_cnt,
    epics.upvote_count AS number_of_upvotes,
    COUNT(DISTINCT note_id) AS cnt_comments,
    SUM(CASE WHEN LOWER(notes_alltime.comment_content) LIKE
      ANY ('%github%', '%bitbucket%', '%jenkins%', '%azure', '%svn%', '%microsoft%', '%atlassian%', '%perforce%', '%visual studio%', '%amazon%', '%aws%', '%bamboo%', '%circleci%')
      THEN 1 ELSE 0 END)
    AS is_competitor_mentioned_flag,
    SUM(CASE WHEN
         (LOWER(notes_alltime.comment_content) LIKE ANY ('%gitlab.zendesk%', '%gitlab.salesforce%', '%gitlab.lightning.force%') AND LOWER(notes_alltime.comment_content) LIKE ('%customer%')) --search through customer mentions linked to customer url
          OR
         LOWER(notes_alltime.comment_content) LIKE ANY ('%~customer%', '%~"gitlab premium" customer%', '%~"gitlab ultimate" customer%', '%"~self-managed" customer%', '%~"gitlab dedicated" customer%', '%~"gitlab premium" saas%') --search through customer mentions linked to
    THEN 1 ELSE 0 END) AS is_customer_mentioned_flag,
    SUM(CASE
      WHEN LOWER(notes_alltime.comment_content) = '+1' THEN 1 ELSE 0 END)
    AS is_comment_requesting_plus_1_flag
    /*a.is_label_quality AS is_label_quality,
    a.is_label_section_dev AS is_label_section_dev */
FROM sentiment_scores as sentiment
LEFT JOIN user_epics as epics
ON sentiment.issue_id = epics.issue_id
LEFT JOIN internal_issues as issues
ON sentiment.issue_id = issues.issue_id
LEFT JOIN internal_notes_updated_issue_level as notes --recently updated comments on issue level
ON sentiment.issue_id = notes.noteable_id
LEFT JOIN internal_notes_alltime_comment_level as notes_alltime --comments level
ON sentiment.issue_id = notes_alltime.noteable_id

