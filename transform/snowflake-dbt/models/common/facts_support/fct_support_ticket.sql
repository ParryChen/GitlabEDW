{{ simple_cte([
    ('source', 'prep_support_ticket_sla')
]) }},

final AS (

  SELECT 
    -- Primary identifiers
    {{ dbt_utils.generate_surrogate_key([
      'dim_support_ticket_id', 
      'updated_at'
    ]) }}                                 AS fct_support_ticket_sk,
    dim_support_ticket_id,
    external_id,

    -- Foreign keys
    assignee_id,
    brand_id,
    forum_topic_id,
    dim_support_organization_id,
    requester_id,
    submitter_id,
    group_id,
    custom_status_id,
    problem_id,
    dim_support_ticket_form_id,
    merged_ticket_ids,
    followup_ids,
    satisfaction_rating_id,

    -- Ticket attributes
    has_incidents,
    allow_channelback,
    allow_attachments,
    ticket_url,

    -- GitLab custom fields 
    ticket_weight,
    ces_score,

    -- Timestamps
    created_at,
    updated_at,
    due_at,
    first_reply_at,
    initially_assigned_at,
    assigned_at,
    assignee_updated_at,
    latest_comment_added_at,
    first_solved_at,        
    last_solved_at,         
    last_closed_at,         
    solved_at,              -- Default: first_solved_at for backward compatibility
    satisfaction_rating_created_at,

    -- Flags
    is_public,
    is_assignee_ooo,
    is_duplicate,
    is_follow_up,
    is_2fa,
    is_engineering_involved,
    is_closed,
    is_reduced_effort,
    has_plan,
    was_first_reply_sla_achieved,

    -- Resolution information (calendar hours)
    time_to_first_resolution_minutes,  
    time_to_last_resolution_minutes,   
    time_to_resolve_minutes,           -- Default: first_resolution for backward compatibility
    time_to_resolve_hours,
    time_to_first_manual_resolution_minutes,
    time_to_last_manual_resolution_minutes,
    
    -- First Reply Time
    first_reply_time_minutes,
    first_reply_time_hours,
    first_reply_time_sla_target_hours,

    -- Agent and operational metrics (calendar hours)
    agent_wait_time_minutes,
    on_hold_time_minutes,
    total_replies,
    reopens,  
    assignee_station_number,
    group_station_number,

    -- Wait time metrics (calendar hours)
    requester_wait_time_minutes,
    customer_wait_time_minutes,
    customer_wait_time_hours,
    customer_wait_time_ratio,
    requester_wait_time_hours,

    -- Business hours metrics
    time_to_resolve_minutes_business_hours,
    time_to_first_resolution_minutes_business_hours,
    time_to_last_resolution_minutes_business_hours,
    time_to_first_manual_resolution_minutes_business_hours,
    time_to_last_manual_resolution_minutes_business_hours,
    first_reply_time_minutes_business_hours,
    requester_wait_time_minutes_business_hours,
    agent_wait_time_minutes_business_hours,
    on_hold_time_minutes_business_hours,

    -- Customer satisfaction metrics
    satisfaction_rating_score
  FROM source
)

SELECT * 
FROM final