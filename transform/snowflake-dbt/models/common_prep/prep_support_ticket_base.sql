{{ simple_cte([
    ('ticket_source', 'zendesk_fivetran_ticket_source'),
    ('ticket_tags_source', 'zendesk_fivetran_ticket_tag_source'),
    ('satisfaction_rating_source', 'zendesk_fivetran_satisfaction_rating_source')
]) }},

satisfaction_ratings AS (

  SELECT
    satisfaction_rating_id,
    ticket_id          AS dim_support_ticket_id,
    created_at         AS satisfaction_rating_created_at,
    satisfaction_score AS satisfaction_rating_score
  FROM satisfaction_rating_source
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY ticket_id
    ORDER BY created_at DESC NULLS LAST
  ) = 1

),

ticket_tags AS (

  SELECT
    ticket_id           AS dim_support_ticket_id,
    -- Create a list of the tags associated with a given ticket
    COALESCE(
      LISTAGG(LOWER(tag_name), ', ')
      WITHIN GROUP (ORDER BY tag_name),
      ''
    )                   AS ticket_tags,
    -- Also create array for precise tag matching
    ARRAY_AGG(tag_name) AS ticket_tags_array
  FROM ticket_tags_source
  GROUP BY 1

),

final AS (

  SELECT
    -- Primary identifiers
    ticket_source.ticket_id                                               AS dim_support_ticket_id,
    ticket_source.external_id,

    -- Foreign keys
    ticket_source.assignee_id,
    ticket_source.brand_id,
    ticket_source.forum_topic_id,
    ticket_source.organization_id                                         AS dim_support_organization_id,
    ticket_source.requester_id,
    ticket_source.submitter_id,
    ticket_source.group_id,
    ticket_source.custom_status_id,
    ticket_source.problem_id,
    ticket_source.ticket_form_id                                          AS dim_support_ticket_form_id,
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

    -- Relationship arrays
    ticket_source.merged_ticket_ids,
    ticket_source.followup_ids,

    -- Timestamps
    ticket_source.created_at,
    ticket_source.updated_at,
    ticket_source.due_at,

    -- Add ticket tags (both formats for compatibility)
    ticket_tags.ticket_tags,
    ticket_tags.ticket_tags_array,

    -- Columns for downstream filtering with enhanced reduced effort logic
    IFF(
      ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['closed_by_merge'::VARIANT]),
      TRUE, FALSE
    )                                                                     AS is_duplicate,

    IFF(
      ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['followup_ticket'::VARIANT]),
      TRUE, FALSE
    )                                                                     AS is_follow_up,

    IFF(CONTAINS(ticket_tags.ticket_tags, 'autoresponder_'), TRUE, FALSE) AS is_2fa,

    IFF(
      CONTAINS(ticket_tags.ticket_tags, 'gitlab_issue_link')
      OR CONTAINS(ticket_tags.ticket_tags, 'gitlab_merge_request_link'),
      TRUE,
      FALSE
    )                                                                     AS is_engineering_involved,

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
    OR (
      ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['email_suppression_autochecked'::VARIANT])
      AND ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['free_customer'::VARIANT])
    )
    OR (
      ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['verification_requested'::VARIANT])
      AND ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, ['stage-needsorg'::VARIANT])
    ),
    TRUE,
    FALSE)                                                                AS is_reduced_effort,

    -- Plan classification using precise array matching
    IFF(ARRAYS_OVERLAP(ticket_tags.ticket_tags_array, [
      'starter'::VARIANT, 'premium'::VARIANT, 'ultimate'::VARIANT,
      'gold'::VARIANT, 'silver'::VARIANT, 'bronze'::VARIANT, 'basic'::VARIANT
    ]),
    TRUE,
    FALSE)                                                                AS has_plan,

    IFF(ticket_status IN ('closed', 'solved'), TRUE, FALSE)               AS is_closed,

    -- Satisfaction rating
    satisfaction_ratings.satisfaction_rating_created_at,
    satisfaction_ratings.satisfaction_rating_score

  FROM ticket_source
  LEFT JOIN ticket_tags
    ON ticket_source.ticket_id = ticket_tags.dim_support_ticket_id
  LEFT JOIN satisfaction_ratings
    ON ticket_source.ticket_id = satisfaction_ratings.dim_support_ticket_id

)

SELECT *
FROM final
