{{ simple_cte([
    ('ticket_base', 'prep_support_ticket_base'),
    ('timing_metrics', 'prep_support_ticket_timing_metrics'),
    ('reply_metrics', 'prep_support_ticket_reply_metrics'),
    ('assignment_metrics', 'prep_support_ticket_assignment_metrics'),
    ('business_hours_metrics', 'prep_support_ticket_business_hours')
]) }},

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,
    ticket_base.external_id,

    -- Foreign keys
    ticket_base.assignee_id,
    ticket_base.brand_id,
    ticket_base.forum_topic_id,
    ticket_base.dim_support_organization_id,
    ticket_base.requester_id,
    ticket_base.submitter_id,
    ticket_base.group_id,
    ticket_base.custom_status_id,
    ticket_base.problem_id,
    ticket_base.dim_support_ticket_form_id,
    ticket_base.merged_ticket_ids,
    ticket_base.followup_ids,
    ticket_base.satisfaction_rating_id,

    -- Ticket attributes
    ticket_base.ticket_type,
    ticket_base.ticket_priority,
    ticket_base.ticket_status,
    ticket_base.recipient_email,
    ticket_base.has_incidents,
    ticket_base.is_public,
    ticket_base.allow_channelback,
    ticket_base.allow_attachments,
    ticket_base.submission_channel,
    ticket_base.is_from_messaging_channel,
    ticket_base.ticket_url,

    -- GitLab custom fields 
    ticket_base.area_of_focus,
    ticket_base.support_category,
    ticket_base.ticket_stage,
    ticket_base.company_name,
    ticket_base.support_ticket_category,
    ticket_base.gitlab_install_type,
    ticket_base.is_assignee_ooo,
    ticket_base.ticket_weight,
    ticket_base.gitlab_version,
    ticket_base.customer_priority,
    ticket_base.gitlab_plan,
    ticket_base.support_resolution_codes,
    ticket_base.ticket_arr,
    ticket_base.billing_region,
    ticket_base.sales_contact_email,
    ticket_base.sales_contact_name,
    ticket_base.subscription_email,
    ticket_base.ces_score,
    ticket_base.gitlab_issue_or_merge_request,
    ticket_base.gitlab_issue,
    ticket_base.gitlab_project_path,
    ticket_base.gitlab_namespace,
    ticket_base.resolution_codes_other_description,
    ticket_base.saas_account_resolution_codes,

    -- Relationship arrays
    ticket_base.ticket_tags,
    ticket_base.ticket_tags_array,

    -- Timestamps
    ticket_base.created_at,
    ticket_base.updated_at,
    ticket_base.due_at,

    -- Flags
    ticket_base.is_duplicate,
    ticket_base.is_follow_up,
    ticket_base.is_2fa,
    ticket_base.is_engineering_involved,
    ticket_base.is_reduced_effort,
    ticket_base.has_plan,
    ticket_base.is_closed,

    -- Satisfaction rating
    ticket_base.satisfaction_rating_created_at,
    ticket_base.satisfaction_rating_score,

    -- Resolution information from timing metrics (UPDATED)
    timing_metrics.first_solved_at,
    timing_metrics.last_solved_at,
    timing_metrics.last_closed_at,
    timing_metrics.solved_at,  -- Default: first_solved_at for backward compatibility
    timing_metrics.time_to_first_resolution_minutes,
    timing_metrics.time_to_last_resolution_minutes,
    timing_metrics.time_to_resolve_minutes,  -- Default: first_resolution for backward compatibility
    timing_metrics.time_to_resolve_hours,
    timing_metrics.time_to_first_manual_resolution_minutes,
    timing_metrics.time_to_last_manual_resolution_minutes,

    -- Wait times
    timing_metrics.requester_wait_time_minutes,
    timing_metrics.requester_wait_time_hours,
    timing_metrics.customer_wait_time_minutes,
    timing_metrics.customer_wait_time_hours,
    timing_metrics.customer_wait_time_ratio,
    timing_metrics.agent_wait_time_minutes,
    timing_metrics.agent_wait_time_hours,
    timing_metrics.on_hold_time_minutes,
    timing_metrics.reopens,


    -- First Reply Time from reply metrics
    reply_metrics.first_reply_at,
    reply_metrics.first_reply_time_minutes,
    reply_metrics.first_reply_time_hours,
    reply_metrics.ticket_priority_at_first_reply,
    reply_metrics.total_replies,
    reply_metrics.latest_comment_added_at,

    -- Assignment metrics
    assignment_metrics.initially_assigned_at,
    assignment_metrics.assigned_at,
    assignment_metrics.assignee_updated_at,
    assignment_metrics.assignee_station_number,
    assignment_metrics.group_station_number,

    -- Business hours calculations
    business_hours_metrics.time_to_resolve_minutes_business_hours,
    business_hours_metrics.first_reply_time_minutes_business_hours,
    business_hours_metrics.requester_wait_time_minutes_business_hours,
    business_hours_metrics.agent_wait_time_minutes_business_hours,
    business_hours_metrics.on_hold_time_minutes_business_hours,
    business_hours_metrics.time_to_first_resolution_minutes_business_hours,
    business_hours_metrics.time_to_last_resolution_minutes_business_hours,
    business_hours_metrics.time_to_first_manual_resolution_minutes_business_hours,
    business_hours_metrics.time_to_last_manual_resolution_minutes_business_hours

  FROM ticket_base
  LEFT JOIN timing_metrics
    ON ticket_base.dim_support_ticket_id = timing_metrics.dim_support_ticket_id
  LEFT JOIN reply_metrics
    ON ticket_base.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
  LEFT JOIN assignment_metrics
    ON ticket_base.dim_support_ticket_id = assignment_metrics.dim_support_ticket_id
  LEFT JOIN business_hours_metrics
    ON ticket_base.dim_support_ticket_id = business_hours_metrics.dim_support_ticket_id

)

SELECT *
FROM final