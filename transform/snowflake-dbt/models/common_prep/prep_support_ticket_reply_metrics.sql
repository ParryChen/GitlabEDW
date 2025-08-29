{{ simple_cte([
    ('ticket_comments', 'prep_support_ticket_comment'),
    ('user_source', 'zendesk_fivetran_user_source'),
    ('ticket_base', 'prep_support_ticket_base'),
    ('ticket_field_history', 'prep_support_ticket_field_history')
]) }},

-- Improved First Reply Time Calculation
ticket_comments_with_roles AS (

  SELECT
    ticket_comments.dim_support_ticket_comment_id AS comment_id,
    ticket_comments.dim_support_ticket_id         AS ticket_id,
    ticket_base.created_at                        AS ticket_created_at,
    ticket_comments.created_at                    AS comment_created_at,
    ticket_comments.is_public,
    ticket_comments.comment_submission_channel,

    -- Improved agent classification logic
    CASE
      -- All GitLab Support Organization users are considered agents
      -- This includes all known support roles: 1288263, 8869919308956, 360004957599, 360001716320
      WHEN user_source.organization_id = 28655938 THEN 'gitlab_agent'

      -- Ticket-specific roles (fallback for edge cases)
      WHEN ticket_comments.dim_support_user_id = ticket_base.assignee_id THEN 'assigned_agent'
      WHEN ticket_comments.dim_support_user_id = ticket_base.requester_id THEN 'customer'
      WHEN ticket_comments.dim_support_user_id = ticket_base.submitter_id THEN 'submitter'

      -- Filter out known automated/bot comments
      WHEN ticket_comments.comment_submission_channel = 'api' AND ticket_comments.dim_support_user_id IN (371478771020) THEN 'bot' -- Known automation user
      WHEN ticket_comments.ticket_comment_body_text LIKE '%This organization has an Assigned Support Engineer%' THEN 'bot'
      WHEN ticket_comments.ticket_comment_body_text LIKE '%Organization Notes%' THEN 'bot'
      WHEN ticket_comments.ticket_comment_body_text LIKE '%## This organization has%' THEN 'bot'

      -- Fallback classification for other users
      WHEN ticket_comments.comment_submission_channel = 'web' AND ticket_comments.dim_support_user_id != ticket_base.requester_id THEN 'likely_agent'
      WHEN ticket_comments.comment_submission_channel = 'api' AND ticket_comments.dim_support_user_id != ticket_base.requester_id THEN 'likely_agent'

      ELSE 'other'
    END                                           AS commenter_type

  FROM ticket_comments
  INNER JOIN ticket_base ON ticket_comments.dim_support_ticket_id = ticket_base.dim_support_ticket_id
  LEFT JOIN user_source ON ticket_comments.dim_support_user_id = user_source.user_id
  WHERE ticket_comments.is_public = TRUE  -- Only public comments count for FRT

),

-- Filter for legitimate agent responses for first reply time calculation
filtered_agent_comments AS (

  SELECT *
  FROM ticket_comments_with_roles
  WHERE (
    commenter_type IN ('gitlab_agent', 'assigned_agent')
    -- Include likely agents who respond via 'web' channel
    OR (commenter_type = 'likely_agent' AND comment_submission_channel = 'web')
  )
  AND commenter_type != 'bot'  -- Exclude automated comments
  AND comment_created_at > ticket_created_at  -- Response must be after ticket creation

),

-- Calculate first reply time based on first legitimate agent response
first_reply_time AS (

  SELECT
    ticket_id               AS dim_support_ticket_id,
    MIN(comment_created_at) AS first_agent_response_at
  FROM filtered_agent_comments
  GROUP BY ticket_id

),

-- Calculate total agent replies
agent_replies AS (
  SELECT
    ticket_id AS dim_support_ticket_id,
    COUNT(*)  AS total_agent_replies
  FROM filtered_agent_comments
  GROUP BY ticket_id
),

-- Calculate latest comment timestamp
latest_comments AS (
  SELECT
    dim_support_ticket_id,
    MAX(created_at) AS latest_comment_added_at
  FROM ticket_comments
  WHERE is_public = TRUE
  GROUP BY dim_support_ticket_id
),

-- Get priority at first reply
priority_at_first_reply AS (

  SELECT
    first_reply_time.dim_support_ticket_id,
    COALESCE(ticket_field_history.field_value, ticket_base.ticket_priority) AS ticket_priority_at_first_reply
  FROM first_reply_time
  INNER JOIN ticket_base
    ON first_reply_time.dim_support_ticket_id = ticket_base.dim_support_ticket_id
  LEFT JOIN ticket_field_history
    ON first_reply_time.dim_support_ticket_id = ticket_field_history.dim_support_ticket_id
      AND ticket_field_history.field_name = 'priority'
      AND first_reply_time.first_agent_response_at >= ticket_field_history.updated_at -- only get updates prior to or at the first reply time
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY first_reply_time.dim_support_ticket_id
    ORDER BY ticket_field_history.updated_at DESC NULLS LAST
  ) = 1

),

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,

    -- First reply timing
    first_reply_time.first_agent_response_at                              AS first_reply_at,
    DATEDIFF(
      'minute',
      ticket_base.created_at,
      first_reply_time.first_agent_response_at
    )                                                                     AS first_reply_time_minutes,
    ROUND(first_reply_time_minutes / 60.0, 2)                             AS first_reply_time_hours,

    -- Priority at first reply
    priority_at_first_reply.ticket_priority_at_first_reply,

    -- Agent reply metrics
    COALESCE(agent_replies.total_agent_replies, 0)                        AS total_replies,

    -- Latest comment timing
    latest_comments.latest_comment_added_at

  FROM ticket_base
  LEFT JOIN first_reply_time
    ON ticket_base.dim_support_ticket_id = first_reply_time.dim_support_ticket_id
  LEFT JOIN priority_at_first_reply
    ON ticket_base.dim_support_ticket_id = priority_at_first_reply.dim_support_ticket_id
  LEFT JOIN agent_replies
    ON ticket_base.dim_support_ticket_id = agent_replies.dim_support_ticket_id
  LEFT JOIN latest_comments
    ON ticket_base.dim_support_ticket_id = latest_comments.dim_support_ticket_id

)

SELECT *
FROM final