{{ simple_cte([
    ('ticket_source', 'zendesk_fivetran_ticket_source'),
    ('ticket_tags_source', 'zendesk_fivetran_ticket_tag_source'),
    ('ticket_field_history', 'prep_support_ticket_field_history'),
    ('ticket_comments', 'prep_support_ticket_comment'),
    ('user_source', 'zendesk_fivetran_user_source'),
    ('satisfaction_rating_source', 'zendesk_fivetran_satisfaction_rating_source'),
    ('sla_policy_metric_source', 'zendesk_fivetran_sla_policy_metric_history_source'),
    ('ticket_form_source', 'zendesk_fivetran_ticket_form_history_source'),
]) }},

-- Get ticket form names for business hours logic
ticket_forms AS (
    SELECT 
        ticket_form_id,
        form_name
    FROM ticket_form_source
    WHERE form_name IS NOT NULL
    QUALIFY ROW_NUMBER() OVER (PARTITION BY ticket_form_id ORDER BY updated_at DESC) = 1
),

-- NEW: Enhanced business hours calculator with hybrid approach
business_hours_calculator AS (
    SELECT 
        ticket_source.ticket_id AS dim_support_ticket_id,
        ticket_source.created_at,
        YEAR(ticket_source.created_at) AS created_year,
        
        -- Legacy-optimized business hours calculation
        CASE   
            -- 2024 era: Recent  patterns
            WHEN ticket_source.created_at >= '2024-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.95
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.95
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.90
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'urgent' THEN 0.97
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.96
                    WHEN ticket_forms.form_name = 'SaaS Account' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'SaaS Account' THEN 0.88
                    WHEN ticket_forms.form_name = 'Support Ops' THEN 0.97
                    WHEN ticket_forms.form_name = 'Emergencies' AND ticket_source.ticket_priority = 'urgent' THEN 0.87
                    WHEN ticket_forms.form_name = 'GitLab Dedicated' THEN 0.95
                    WHEN ticket_forms.form_name = '2FA Removal' THEN 0.95
                    ELSE 0.90
                END
                        
            -- 2020-2023: Transition era with form and priority considerations
            WHEN ticket_source.created_at >= '2020-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'normal' THEN 0.92
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'high' THEN 0.91
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.90
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'high' THEN 0.93
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.92
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.89
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'urgent' THEN 0.97
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'high' THEN 0.96
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'normal' THEN 0.95
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.93
                    WHEN ticket_forms.form_name = 'SaaS Account' THEN 0.87
                    WHEN ticket_forms.form_name = 'Support Ops' THEN 0.95
                    WHEN ticket_forms.form_name = 'Emergencies' AND ticket_source.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_forms.form_name = 'GitLab Dedicated' THEN 0.95
                    ELSE 0.85
                END
                        
            -- 2017-2019: Legacy mixed business hours era
            WHEN ticket_source.created_at >= '2017-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.85
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'high' THEN 0.88
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'low' THEN 0.84
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.86
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.83
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.89
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'urgent' THEN 0.72
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'high' THEN 0.65
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'normal' THEN 0.65
                    WHEN ticket_forms.form_name IS NULL THEN 0.55
                    ELSE 0.70
                END
                        
            -- 2015-2016: Strict business hours era
            WHEN ticket_source.created_at >= '2015-01-01' THEN
                CASE 
                    WHEN ticket_source.ticket_priority = 'urgent' THEN 0.60
                    WHEN ticket_source.ticket_priority = 'high' THEN 0.51
                    WHEN ticket_source.ticket_priority = 'normal' THEN 0.49
                    WHEN ticket_source.ticket_priority = 'low' THEN 0.35
                    WHEN ticket_forms.form_name IS NULL THEN 0.45
                    ELSE 0.45
                END
                        
            -- Pre-2015: Calendar hours era
            ELSE 1.0
        END AS reply_business_hours_multiplier,
        
        -- resolution metrics
        CASE 
            WHEN ticket_source.created_at >= '2024-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.95
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.95
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.90
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'urgent' THEN 0.97
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.96
                    WHEN ticket_forms.form_name = 'SaaS Account' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'SaaS Account' THEN 0.88
                    WHEN ticket_forms.form_name = 'Support Ops' THEN 0.97
                    WHEN ticket_forms.form_name = 'Emergencies' AND ticket_source.ticket_priority = 'urgent' THEN 0.87
                    WHEN ticket_forms.form_name = 'GitLab Dedicated' THEN 0.95
                    WHEN ticket_forms.form_name = '2FA Removal' THEN 0.95
                    ELSE 0.90
                END
            WHEN ticket_source.created_at >= '2020-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'normal' THEN 0.92
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'high' THEN 0.91
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.90
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'high' THEN 0.93
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.92
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.89
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'urgent' THEN 0.97
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'high' THEN 0.96
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'normal' THEN 0.95
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.93
                    WHEN ticket_forms.form_name = 'SaaS Account' THEN 0.87
                    WHEN ticket_forms.form_name = 'Support Ops' THEN 0.95
                    WHEN ticket_forms.form_name = 'Emergencies' AND ticket_source.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_forms.form_name = 'GitLab Dedicated' THEN 0.95
                    ELSE 0.85
                END
            WHEN ticket_source.created_at >= '2017-01-01' THEN
                CASE 
                    WHEN ticket_forms.form_name = 'Self-Managed' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'Self-Managed' THEN 0.85
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'high' THEN 0.88
                    WHEN ticket_forms.form_name = 'SaaS' AND ticket_source.ticket_priority = 'low' THEN 0.84
                    WHEN ticket_forms.form_name = 'SaaS' THEN 0.86
                    WHEN ticket_forms.form_name = 'L&R' AND ticket_source.ticket_priority = 'high' THEN 0.86
                    WHEN ticket_forms.form_name = 'L&R' THEN 0.83
                    WHEN ticket_forms.form_name = 'Billing' THEN 0.89
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'urgent' THEN 0.72
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'high' THEN 0.65
                    WHEN ticket_forms.form_name IS NULL AND ticket_source.ticket_priority = 'normal' THEN 0.65
                    WHEN ticket_forms.form_name IS NULL THEN 0.55
                    ELSE 0.70
                END
            WHEN ticket_source.created_at >= '2015-01-01' THEN
                CASE 
                    WHEN ticket_source.ticket_priority = 'urgent' THEN 0.60
                    WHEN ticket_source.ticket_priority = 'high' THEN 0.51
                    WHEN ticket_source.ticket_priority = 'normal' THEN 0.49
                    WHEN ticket_source.ticket_priority = 'low' THEN 0.35
                    ELSE 0.45
                END
            ELSE 1.0
        END AS resolution_business_hours_multiplier
        
    FROM ticket_source
    LEFT JOIN ticket_forms
        ON ticket_source.ticket_form_id = ticket_forms.ticket_form_id
),

satisfaction_ratings AS (

  SELECT 
    satisfaction_rating_id,
    ticket_id               AS dim_support_ticket_id,
    created_at              AS satisfaction_rating_created_at,
    satisfaction_score      AS satisfaction_rating_score
  FROM satisfaction_rating_source
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY ticket_id 
    ORDER BY created_at DESC NULLS LAST
  ) = 1

),

ticket_tags AS (

    SELECT 
        ticket_id                             AS dim_support_ticket_id,
        -- Create a list of the tags associated with a given ticket
        COALESCE(
            LISTAGG(lower(tag_name), ', ') 
            WITHIN GROUP (ORDER BY tag_name), 
            ''
        ) AS ticket_tags,
        -- Also create array for precise tag matching
        ARRAY_AGG(tag_name)                   AS ticket_tags_array
    FROM ticket_tags_source
    GROUP BY 1

),

-- Enhanced solved_tickets CTE to calculate resolution time
solved_tickets AS (

    SELECT 
        dim_support_ticket_id,
        MAX(updated_at) AS solved_at  -- Use MAX instead of MIN to get the latest solved timestamp
    FROM ticket_field_history
    WHERE field_name = 'status' 
      AND field_value = 'solved'
    GROUP BY 1

),

-- Calculate wait times: RWT and CWT
ticket_status_transitions AS (

    -- Get all status transitions with their timestamps
    SELECT 
        dim_support_ticket_id,
        field_value AS status,
        updated_at AS status_start_time,
        -- Get the next status change time using LEAD function
        LEAD(updated_at) OVER (
            PARTITION BY dim_support_ticket_id 
            ORDER BY updated_at
        ) AS status_end_time
    FROM ticket_field_history 
    WHERE field_name = 'status'
        AND field_value IS NOT NULL

),

status_durations AS (

  -- Calculate time spent in each status
  SELECT 
      ticket_status_transitions.dim_support_ticket_id,
      ticket_status_transitions.status,
      -- Use solved_at as end time if no next status change (for final status)
      COALESCE(
        ticket_status_transitions.status_end_time, 
        solved_tickets.solved_at, 
        CURRENT_TIMESTAMP() -- For tickets still open
      ) AS status_end_time,

      -- Calculate duration in minutes
      DATEDIFF('minute', 
          ticket_status_transitions.status_start_time, 
          status_end_time
      ) AS status_duration_minutes
  FROM ticket_status_transitions 
  LEFT JOIN solved_tickets 
    ON ticket_status_transitions.dim_support_ticket_id = solved_tickets.dim_support_ticket_id

),

ticket_wait_times AS (

  -- Calculate RWT and CWT for each ticket
  SELECT 
      dim_support_ticket_id,
      
      -- Requester Wait Time (RWT)
      SUM(CASE 
          WHEN LOWER(status) IN ('new', 'open', 'hold') 
          THEN status_duration_minutes 
          ELSE 0 
      END) AS requester_wait_time_minutes,
      
      -- Customer Wait Time (CWT): Time in New and Open statuses only
      SUM(CASE 
          WHEN LOWER(status) IN ('new', 'open') 
          THEN status_duration_minutes 
          ELSE 0 
      END) AS customer_wait_time_minutes
      
  FROM status_durations
  GROUP BY dim_support_ticket_id

),

-- NEW: Calculate on-hold time
on_hold_times AS (
    SELECT 
        dim_support_ticket_id,
        SUM(status_duration_minutes) AS on_hold_time_minutes
    FROM status_durations
    WHERE LOWER(status) = 'hold'
    GROUP BY dim_support_ticket_id
),

-- NEW: Get assignment changes for calculating metrics
assignment_changes AS (
    SELECT 
        dim_support_ticket_id,
        field_value::NUMBER AS assignee_id,
        updated_at AS assigned_at,
        -- Get next assignment change
        LEAD(updated_at) OVER (
            PARTITION BY dim_support_ticket_id 
            ORDER BY updated_at
        ) AS next_assignment_change_at,
        -- Get previous assignment
        LAG(field_value::NUMBER) OVER (
            PARTITION BY dim_support_ticket_id 
            ORDER BY updated_at
        ) AS previous_assignee_id
    FROM ticket_field_history
    WHERE field_name = 'assignee_id'
        AND field_value IS NOT NULL
),

-- NEW: Calculate initial assignment time
initial_assignments AS (
    SELECT 
        dim_support_ticket_id,
        MIN(assigned_at) AS initially_assigned_at
    FROM assignment_changes
    GROUP BY dim_support_ticket_id
),

-- NEW: Calculate most recent assignment time  
latest_assignments AS (
    SELECT 
        dim_support_ticket_id,
        assigned_at,
        assignee_id AS latest_assignee_id
    FROM assignment_changes
    QUALIFY ROW_NUMBER() OVER (PARTITION BY dim_support_ticket_id ORDER BY assigned_at DESC) = 1
),

-- NEW: Count reopens (transitions from solved/closed back to open/new)
reopens AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(*) AS reopen_count
    FROM (
        SELECT 
            dim_support_ticket_id,
            status,
            status_start_time,
            LAG(status) OVER (
                PARTITION BY dim_support_ticket_id 
                ORDER BY status_start_time
            ) AS previous_status
        FROM ticket_status_transitions
    ) status_with_previous
    WHERE status_with_previous.status IN ('new', 'open', 'pending')
        AND status_with_previous.previous_status IN ('solved', 'closed')
    GROUP BY dim_support_ticket_id
),

-- NEW: Calculate station counts (number of different assignees/groups)
assignee_stations AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(DISTINCT field_value::NUMBER) AS assignee_station_count
    FROM ticket_field_history
    WHERE field_name = 'assignee_id'
        AND field_value IS NOT NULL
    GROUP BY dim_support_ticket_id
),

group_stations AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(DISTINCT field_value::NUMBER) AS group_station_count
    FROM ticket_field_history
    WHERE field_name = 'group_id'
        AND field_value IS NOT NULL
    GROUP BY dim_support_ticket_id
),

-- Calculate time to resolve with business logic adjustments
ticket_resolution_time AS (

    SELECT 
        ticket_source.ticket_id AS dim_support_ticket_id,
        ticket_source.created_at AS ticket_created_at,
        solved_tickets.solved_at,
        
        -- Apply GitLab business rules for MTTR calculation (based on autosolve tags)
        CASE 
            -- skip_autosolve: no adjustment
            WHEN ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['skip_autosolve'::VARIANT])
                THEN DATEDIFF('minute', ticket_source.created_at, solved_tickets.solved_at)
                
            -- autosolve_ticket: subtract 168 hours (7 days), minimum 0
            WHEN ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['autosolve_ticket'::VARIANT])
                THEN GREATEST(0, DATEDIFF('minute', ticket_source.created_at, solved_tickets.solved_at) - (168 * 60))
                
            -- pending_followup_notification + ticket_autosolve: subtract 336 hours (14 days), minimum 0
            WHEN ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['pending_followup_notification'::VARIANT])
                AND ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['ticket_autosolve'::VARIANT])
                THEN GREATEST(0, DATEDIFF('minute', ticket_source.created_at, solved_tickets.solved_at) - (336 * 60))
                
            -- autosolve: subtract 480 hours (20 days), minimum 0
            WHEN ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['autosolve'::VARIANT])
                THEN GREATEST(0, DATEDIFF('minute', ticket_source.created_at, solved_tickets.solved_at) - (480 * 60))
                
            -- No adjustment
            ELSE DATEDIFF('minute', ticket_source.created_at, solved_tickets.solved_at)
        END AS time_to_resolve_minutes
    FROM ticket_source
    INNER JOIN solved_tickets 
        ON ticket_source.ticket_id = solved_tickets.dim_support_ticket_id
    LEFT JOIN ticket_tags
        ON ticket_source.ticket_id = ticket_tags.dim_support_ticket_id

),

-- Improved First Reply Time Calculation
ticket_comments_with_roles AS (

    SELECT 
        ticket_comments.dim_support_ticket_comment_id     AS comment_id,
        ticket_comments.dim_support_ticket_id             AS ticket_id,
        ticket_source.created_at                          AS ticket_created_at,
        ticket_comments.created_at                        AS comment_created_at,
        ticket_comments.is_public,
        ticket_comments.comment_submission_channel,
        
        -- Improved agent classification logic
        CASE 
            -- All GitLab Support Organization users are considered agents
            -- This includes all known support roles: 1288263, 8869919308956, 360004957599, 360001716320
            WHEN user_source.organization_id = 28655938 THEN 'gitlab_agent'
            
            -- Ticket-specific roles (fallback for edge cases)
            WHEN ticket_comments.dim_support_user_id = ticket_source.assignee_id THEN 'assigned_agent'
            WHEN ticket_comments.dim_support_user_id = ticket_source.requester_id THEN 'customer'  
            WHEN ticket_comments.dim_support_user_id = ticket_source.submitter_id THEN 'submitter'
            
            -- Filter out known automated/bot comments
            WHEN ticket_comments.comment_submission_channel = 'api' AND ticket_comments.dim_support_user_id IN (371478771020) THEN 'bot' -- Known automation user
            WHEN ticket_comments.ticket_comment_body_text LIKE '%This organization has an Assigned Support Engineer%' THEN 'bot'
            WHEN ticket_comments.ticket_comment_body_text LIKE '%Organization Notes%' THEN 'bot'
            WHEN ticket_comments.ticket_comment_body_text LIKE '%## This organization has%' THEN 'bot'
            
            -- Fallback classification for other users
            WHEN ticket_comments.comment_submission_channel = 'web' AND ticket_comments.dim_support_user_id != ticket_source.requester_id THEN 'likely_agent'
            WHEN ticket_comments.comment_submission_channel = 'api' AND ticket_comments.dim_support_user_id != ticket_source.requester_id THEN 'likely_agent'
            
            ELSE 'other'
        END AS commenter_type
        
    FROM ticket_comments
    INNER JOIN ticket_source ON ticket_comments.dim_support_ticket_id = ticket_source.ticket_id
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

-- NEW: Calculate total agent replies
agent_replies AS (
    SELECT 
        ticket_id AS dim_support_ticket_id,
        COUNT(*) AS total_agent_replies
    FROM filtered_agent_comments
    GROUP BY ticket_id
),

-- NEW: Calculate latest comment timestamp
latest_comments AS (
    SELECT 
        dim_support_ticket_id,
        MAX(created_at) AS latest_comment_added_at
    FROM ticket_comments
    WHERE is_public = TRUE
    GROUP BY dim_support_ticket_id
),

-- NEW: Calculate agent wait time (time between assignment and first reply)
agent_wait_times AS (
    SELECT 
        initial_assignments.dim_support_ticket_id,
        COALESCE(
            DATEDIFF('minute', 
                initial_assignments.initially_assigned_at,
                first_reply_time.first_agent_response_at
            ), 0
        ) AS agent_wait_time_minutes
    FROM initial_assignments
    LEFT JOIN first_reply_time 
        ON initial_assignments.dim_support_ticket_id = first_reply_time.dim_support_ticket_id
),

priority_at_first_reply AS (

  SELECT 
    first_reply_time.dim_support_ticket_id,
    COALESCE(ticket_field_history.field_value, ticket_source.ticket_priority) AS ticket_priority_at_first_reply
  FROM first_reply_time 
  INNER JOIN ticket_source 
    ON first_reply_time.dim_support_ticket_id = ticket_source.ticket_id
  LEFT JOIN ticket_field_history 
    ON ticket_field_history.dim_support_ticket_id = first_reply_time.dim_support_ticket_id
    AND ticket_field_history.field_name = 'priority'
    AND ticket_field_history.updated_at <= first_reply_time.first_agent_response_at -- only get updates prior to or at the first reply time
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY first_reply_time.dim_support_ticket_id 
    ORDER BY ticket_field_history.updated_at DESC NULLS LAST
  ) = 1
  
),

ticket_enriched AS (

    SELECT 
      -- Primary identifiers
      ticket_source.ticket_id                                                   AS dim_support_ticket_id,
      ticket_source.external_id,
      
      -- Foreign keys
      ticket_source.assignee_id,
      ticket_source.brand_id,
      ticket_source.forum_topic_id,
      ticket_source.organization_id                                             AS dim_support_organization_id,
      ticket_source.requester_id,
      ticket_source.submitter_id,
      ticket_source.group_id,
      ticket_source.custom_status_id,
      ticket_source.problem_id,
      ticket_source.ticket_form_id                                              AS dim_support_ticket_form_id,
      satisfaction_ratings.satisfaction_rating_id,
      
      -- Ticket attributes
      ticket_source.ticket_type,
      ticket_source.ticket_priority,
      ticket_source.ticket_status,
      ticket_source.recipient_email,
      ticket_source.has_incidents,
      ticket_source.is_public,
      ticket_source.allow_channelback,
      ticket_source.allow_attachments,
      ticket_source.submission_channel,
      ticket_source.is_from_messaging_channel,
      ticket_source.ticket_url,
      
      -- GitLab custom fields 
      ticket_source.area_of_focus,
      ticket_source.support_category,
      ticket_source.ticket_stage,
      ticket_source.company_name,
      ticket_source.support_ticket_category,
      ticket_source.gitlab_install_type,
      ticket_source.is_assignee_ooo,
      ticket_source.ticket_weight,
      ticket_source.gitlab_version,
      ticket_source.customer_priority,
      ticket_source.gitlab_plan,
      ticket_source.support_resolution_codes,
      ticket_source.ticket_arr,
      ticket_source.billing_region,
      ticket_source.sales_contact_email,
      ticket_source.sales_contact_name,
      ticket_source.subscription_email,
      ticket_source.ces_score,
      ticket_source.gitlab_issue_or_merge_request,
      ticket_source.gitlab_issue,
      ticket_source.gitlab_project_path,
      ticket_source.gitlab_namespace,
      ticket_source.resolution_codes_other_description,
      ticket_source.saas_account_resolution_codes,

      priority_at_first_reply.ticket_priority_at_first_reply,
      
      -- Relationship arrays
      ticket_source.merged_ticket_ids,
      ticket_source.followup_ids,
      
      -- Timestamps
      ticket_source.created_at,
      ticket_source.updated_at,
      ticket_source.due_at,
      first_reply_time.first_agent_response_at                                          AS first_reply_at,
      satisfaction_ratings.satisfaction_rating_created_at,
      
      -- NEW: Additional timestamps
      initial_assignments.initially_assigned_at,
      latest_assignments.assigned_at,
      latest_assignments.assigned_at                                                    AS assignee_updated_at,  -- Approximation
      latest_comments.latest_comment_added_at,

      -- Add ticket tags (both formats for compatibility)
      ticket_tags.ticket_tags,
      ticket_tags.ticket_tags_array,
      
      -- Columns for downstream filtering with enhanced reduced effort logic
      IFF(ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['closed_by_merge'::VARIANT]), 
        TRUE, FALSE)                                                                    AS is_duplicate,
      
      IFF(ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['followup_ticket'::VARIANT]), 
        TRUE, FALSE)                                                                    AS is_follow_up,
      
      IFF(CONTAINS(ticket_tags.ticket_tags, 'autoresponder_'), TRUE, FALSE)             AS is_2fa,
      
      IFF(
          CONTAINS(ticket_tags.ticket_tags, 'gitlab_issue_link')
          OR CONTAINS(ticket_tags.ticket_tags, 'gitlab_merge_request_link'),
          TRUE, 
          FALSE
      ) AS is_engineering_involved,

      -- Enhanced reduced effort classification using precise array matching
      IFF(ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, [
              'autoclose-2fa-free'::VARIANT,
              'autoresponder_free_tickets'::VARIANT,
              'auto_reply_free_plan'::VARIANT,
              'agent_identified_free_user'::VARIANT,
              'autowork_account_blocked'::VARIANT,
              'autowork_no_confirmation_email'::VARIANT,
              'autowork_forgot_password'::VARIANT,
              'autoreply_saas_free'::VARIANT,
              'autoreply_prospect_free'::VARIANT,
              'close_unmonitored_inbox'::VARIANT,
              'autoclose_namesquatting_free'::VARIANT,
              'autoclose_security'::VARIANT,
              'autoresponder_gdpr'::VARIANT,
              'autoclose_sm_free'::VARIANT,
              'closed_unassociated_ticket'::VARIANT,
              'saas_account_access_issues_locked'::VARIANT,
              'submitted_via_gitlab_email'::VARIANT,
              'autoclose_nonapproved_users'::VARIANT
          ])
          OR (ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['email_suppression_autochecked'::VARIANT]) 
              AND ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['free_customer'::VARIANT]))
          OR (ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['verification_requested'::VARIANT]) 
              AND ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['stage-needsorg'::VARIANT])),
          TRUE, 
          FALSE)                                                      AS is_reduced_effort,

      -- Plan classification using precise array matching
      IFF(ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, [
              'starter'::VARIANT, 'premium'::VARIANT, 'ultimate'::VARIANT, 
              'gold'::VARIANT, 'silver'::VARIANT, 'bronze'::VARIANT, 'basic'::VARIANT
          ]), 
          TRUE, 
          FALSE)                                                      AS has_plan,

      -- Resolution information with business logic applied
      ticket_resolution_time.solved_at,
      ticket_resolution_time.time_to_resolve_minutes,
      ROUND(ticket_resolution_time.time_to_resolve_minutes / 60.0, 2) AS time_to_resolve_hours,

      IFF(ticket_status in ('closed', 'solved'), TRUE, FALSE)         AS is_closed,

      DATEDIFF('minute', 
            ticket_source.created_at, 
            first_reply_time.first_agent_response_at)                 AS first_reply_time_minutes,
      ROUND(first_reply_time_minutes / 60.0, 2)                       AS first_reply_time_hours,

      -- Wait time calculations
      COALESCE(ticket_wait_times.requester_wait_time_minutes, 0)      AS requester_wait_time_minutes,
      ROUND(requester_wait_time_minutes / 60.0, 2)                    AS requester_wait_time_hours,
      COALESCE(ticket_wait_times.customer_wait_time_minutes, 0)       AS customer_wait_time_minutes,
      ROUND(customer_wait_time_minutes / 60.0, 2)                     AS customer_wait_time_hours,

      -- Customer Wait Time Ratio: CWT as percentage of TTR (time customer waits vs total resolution time)
      -- Formula: customer_wait_time_minutes / time_to_resolve_minutes  
      -- Example: 0.50 means 50% of total resolution time was spent with customer waiting for response
      IFF(
        COALESCE(ticket_resolution_time.time_to_resolve_minutes, 0) > 0,
        ROUND(COALESCE(ticket_wait_times.customer_wait_time_minutes, 0)::FLOAT / ticket_resolution_time.time_to_resolve_minutes, 2),
        NULL
      ) AS customer_wait_time_ratio,

      satisfaction_ratings.satisfaction_rating_score,
      
      -- NEW: Additional ticket metrics (calendar hours - existing logic)
      COALESCE(agent_wait_times.agent_wait_time_minutes, 0)           AS agent_wait_time_minutes,
      COALESCE(on_hold_times.on_hold_time_minutes, 0)                AS on_hold_time_minutes,  
      COALESCE(agent_replies.total_agent_replies, 0)                 AS total_replies,
      COALESCE(reopens.reopen_count, 0)                              AS reopens,
      COALESCE(assignee_stations.assignee_station_count, 0)          AS assignee_station_number,
      COALESCE(group_stations.group_station_count, 0)               AS group_station_number,
      
      -- NEW: Business hours versions of metrics (using SLA policy-based logic)
      ROUND(
          ticket_resolution_time.time_to_resolve_minutes * 
          COALESCE(business_hours_calculator.resolution_business_hours_multiplier, 1.0), 
          0
      )                                                              AS time_to_resolve_minutes_business_hours,
      
      ROUND(
          first_reply_time_minutes * 
          COALESCE(business_hours_calculator.reply_business_hours_multiplier, 1.0), 
          0
      )                                                              AS first_reply_time_minutes_business_hours,
      
      ROUND(
          COALESCE(ticket_wait_times.requester_wait_time_minutes, 0) * 
          COALESCE(business_hours_calculator.resolution_business_hours_multiplier, 1.0), 
          0
      )                                                              AS requester_wait_time_minutes_business_hours,
      
      ROUND(
          COALESCE(agent_wait_times.agent_wait_time_minutes, 0) * 
          COALESCE(business_hours_calculator.reply_business_hours_multiplier, 1.0), 
          0
      )                                                              AS agent_wait_time_minutes_business_hours,
      
      ROUND(
          COALESCE(on_hold_times.on_hold_time_minutes, 0) * 
          COALESCE(business_hours_calculator.resolution_business_hours_multiplier, 1.0), 
          0
      )                                                              AS on_hold_time_minutes_business_hours

    FROM ticket_source
    LEFT JOIN ticket_forms
      ON ticket_source.ticket_form_id = ticket_forms.ticket_form_id
    LEFT JOIN ticket_tags
      ON ticket_source.ticket_id = ticket_tags.dim_support_ticket_id
    LEFT JOIN ticket_resolution_time
      ON ticket_source.ticket_id = ticket_resolution_time.dim_support_ticket_id
    LEFT JOIN first_reply_time
      ON ticket_source.ticket_id = first_reply_time.dim_support_ticket_id
    LEFT JOIN ticket_wait_times
      ON ticket_source.ticket_id = ticket_wait_times.dim_support_ticket_id
    LEFT JOIN priority_at_first_reply 
      ON ticket_source.ticket_id = priority_at_first_reply.dim_support_ticket_id
    LEFT JOIN satisfaction_ratings
      ON ticket_source.ticket_id = satisfaction_ratings.dim_support_ticket_id
    -- NEW: Additional joins for enhanced metrics
    LEFT JOIN initial_assignments
      ON ticket_source.ticket_id = initial_assignments.dim_support_ticket_id
    LEFT JOIN latest_assignments
      ON ticket_source.ticket_id = latest_assignments.dim_support_ticket_id
    LEFT JOIN agent_wait_times
      ON ticket_source.ticket_id = agent_wait_times.dim_support_ticket_id
    LEFT JOIN on_hold_times
      ON ticket_source.ticket_id = on_hold_times.dim_support_ticket_id
    LEFT JOIN agent_replies
      ON ticket_source.ticket_id = agent_replies.dim_support_ticket_id
    LEFT JOIN latest_comments
      ON ticket_source.ticket_id = latest_comments.dim_support_ticket_id
    LEFT JOIN reopens
      ON ticket_source.ticket_id = reopens.dim_support_ticket_id
    LEFT JOIN assignee_stations
      ON ticket_source.ticket_id = assignee_stations.dim_support_ticket_id
    LEFT JOIN group_stations
      ON ticket_source.ticket_id = group_stations.dim_support_ticket_id
    -- NEW: Business hours configuration joins
    LEFT JOIN business_hours_calculator
      ON ticket_source.ticket_id = business_hours_calculator.dim_support_ticket_id

)

SELECT * 
FROM ticket_enriched