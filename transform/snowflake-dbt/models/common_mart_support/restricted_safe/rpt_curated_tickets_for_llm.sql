{{ simple_cte([
  ('dim_support_ticket', 'dim_support_ticket'),
  ('fct_support_ticket', 'fct_support_ticket')
]) }},

ticket_data AS (
    SELECT
        dim_support_ticket.ticket_subject,
        dim_support_ticket.ticket_description,
        dim_support_ticket.ticket_comments_aggregated,
        fct_support_ticket.created_at
    FROM dim_support_ticket
    LEFT JOIN fct_support_ticket
        ON dim_support_ticket.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
    WHERE fct_support_ticket.created_at >= DATEADD('year', -3, CURRENT_DATE())
        AND fct_support_ticket.dim_support_ticket_form_id = '426148' -- Self Managed Ticket Form
        AND (dim_support_ticket.ticket_status = 'closed' OR dim_support_ticket.ticket_status = 'solved')
        AND dim_support_ticket.ticket_subject IS NOT NULL
        AND LENGTH(dim_support_ticket.ticket_subject) > 10
        AND NOT (
            -- exclude tickets with any of the tags below
            ARRAYS_OVERLAP(dim_support_ticket.ticket_tags_array, [
                'free_plan'::VARIANT, 
                'free_customer'::VARIANT, 
                'free_user_emergency_note'::VARIANT, 
                'autoclose-2fa-free'::VARIANT,
                'autoclose_2fa_free'::VARIANT, 
                'autoclose_alliance_partner_form'::VARIANT, 
                'autoclose_gl_dedicated_form'::VARIANT,
                'autoclose_namesquatting_free'::VARIANT, 
                'autoclose_nonapproved_users'::VARIANT, 
                'autoclose_security'::VARIANT,
                'autoclose_sm_free'::VARIANT, 
                'autoclose_support_hold'::VARIANT, 
                'autoreply_ip_blocked'::VARIANT, 
                'autoreply_prospect_free'::VARIANT,
                'autoreply_saas_free'::VARIANT, 
                'auto_reply_free_plan'::VARIANT, 
                'autoresponder_free_tickets'::VARIANT, 
                'autoresponder_gdpr'::VARIANT,
                'autowork_account_blocked'::VARIANT, 
                'autowork_account_locked'::VARIANT, 
                'autowork_forgot_password'::VARIANT,
                'autowork_namesquatting'::VARIANT, 
                'autowork_no_confirmation_email'::VARIANT, 
                'autowork_notification_emails'::VARIANT,
                'agent_identified_free_user'::VARIANT, 
                'close_unmonitored_inbox'::VARIANT, 
                'closed_unassociated_ticket'::VARIANT,
                'email_suppression_autochecked'::VARIANT,  
                'saas_account_access_issues_locked'::VARIANT,
                'submitted_via_gitlab_email'::VARIANT, 
                'verification_requested'::VARIANT, 
                'stage-needsorg'::VARIANT
            ])
        )
        AND ARRAY_SIZE(FILTER(ticket_tags_array, x -> x::STRING ILIKE '%trial%')) = 0 -- exclude trials

),

final AS (
    SELECT 
        dim_support_ticket_id,
        ticket_subject,
        ticket_description,
        ticket_comments_aggregated
    FROM ticket_data
)

SELECT *
FROM final