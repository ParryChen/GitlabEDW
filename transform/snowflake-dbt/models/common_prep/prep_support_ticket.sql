{{ simple_cte([
    ('ticket_base', 'prep_support_ticket_base'),
    ('timing_metrics', 'prep_support_ticket_timing_metrics'),
    ('reply_metrics', 'prep_support_ticket_reply_metrics'),
    ('assignment_metrics', 'prep_support_ticket_assignment_metrics'),
    ('business_hours', 'prep_support_ticket_business_hours')
]) }},

final AS (

  SELECT
    -- From ticket_base
    ticket_base.dim_support_ticket_id,
    ticket_base.external_id,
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
    ticket_base.satisfaction_rating_id,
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
    ticket_base.merged_ticket_ids,
    ticket_base.followup_ids,
    ticket_base.created_at,
    ticket_base.updated_at,
    ticket_base.due_at,
    ticket_base.ticket_tags,
    ticket_base.ticket_tags_array,
    ticket_base.is_duplicate,
    ticket_base.is_follow_up,
    ticket_base.is_2fa,
    ticket_base.is_engineering_involved,
    ticket_base.is_reduced_effort,
    ticket_base.has_plan,
    ticket_base.is_closed,
    ticket_base.satisfaction_rating_created_at,
    ticket_base.satisfaction_rating_score,

    -- From reply_metrics
    reply_metrics.first_reply_at,
    reply_metrics.first_reply_time_minutes,
    reply_metrics.first_reply_time_hours,
    reply_metrics.ticket_priority_at_first_reply,
    reply_metrics.total_replies,
    reply_metrics.latest_comment_added_at,

    -- From timing_metrics
    timing_metrics.solved_at,
    timing_metrics.time_to_resolve_minutes,
    timing_metrics.time_to_resolve_hours,
    timing_metrics.requester_wait_time_minutes,
    timing_metrics.requester_wait_time_hours,
    timing_metrics.customer_wait_time_minutes,
    timing_metrics.customer_wait_time_hours,
    timing_metrics.customer_wait_time_ratio,
    timing_metrics.agent_wait_time_minutes,
    timing_metrics.agent_wait_time_hours,
    timing_metrics.on_hold_time_minutes,
    timing_metrics.reopens,

    -- From assignment_metrics
    assignment_metrics.initially_assigned_at,
    assignment_metrics.assigned_at,
    assignment_metrics.assignee_updated_at,
    assignment_metrics.assignee_station_number,
    assignment_metrics.group_station_number,

    -- From business_hours
    business_hours.time_to_resolve_minutes_business_hours,
    business_hours.first_reply_time_minutes_business_hours,
    business_hours.requester_wait_time_minutes_business_hours,
    business_hours.agent_wait_time_minutes_business_hours,
    business_hours.on_hold_time_minutes_business_hours

  FROM ticket_base
  LEFT JOIN timing_metrics
    ON ticket_base.dim_support_ticket_id = timing_metrics.dim_support_ticket_id
  LEFT JOIN reply_metrics
    ON ticket_base.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
  LEFT JOIN assignment_metrics
    ON ticket_base.dim_support_ticket_id = assignment_metrics.dim_support_ticket_id
  LEFT JOIN business_hours
    ON ticket_base.dim_support_ticket_id = business_hours.dim_support_ticket_id

)

SELECT *
FROM final
