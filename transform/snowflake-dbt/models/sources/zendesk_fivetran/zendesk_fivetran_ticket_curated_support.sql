{{
  config(
    materialized='table',
    description='Cleaned Zendesk currated tickets with processed comments and filtered tags for analysis'
  )
}}

WITH ticket_data AS (
    SELECT
        i.ticket_id,
        i.ticket_subject,
        i.ticket_description,
        i.created_at,
        i.ticket_status,
        i.ticket_form_id
    FROM {{ ref('zendesk_fivetran_ticket_source') }} i
    WHERE i.created_at >= DATEADD('year', -3, CURRENT_DATE())
        AND i.ticket_form_id = '426148'
        AND (i.ticket_status = 'closed' OR i.ticket_status = 'solved')
        AND i.ticket_subject IS NOT NULL
        AND LENGTH(i.ticket_subject) > 10
),

ticket_comments AS (
    SELECT
        c.ticket_id,
        c.ticket_comment_id,
        c.ticket_comment_body_text
    FROM {{ ref('zendesk_fivetran_ticket_comment_source') }} c
    WHERE c.ticket_comment_body_text IS NOT NULL
        AND NOT (UPPER(TRIM(c.ticket_comment_body_text)) LIKE '## ORGANIZATION NOTES%')
),

ticket_tags AS (
    SELECT
        tt.ticket_id,
        tt.tag_name
    FROM {{ ref('zendesk_fivetran_ticket_tag_source') }} tt
    WHERE tt.tag_name LIKE '%trial%'
        OR tt.tag_name IN (
            'free_plan', 'free_customer', 'free_user_emergency_note', 'autoclose-2fa-free', 
            'autoclose_2fa_free', 'autoclose_alliance_partner_form', 'autoclose_gl_dedicated_form', 
            'autoclose_namesquatting_free', 'autoclose_nonapproved_users', 'autoclose_security', 
            'autoclose_sm_free', 'autoclose_support_hold', 'autoreply_ip_blocked', 'autoreply_prospect_free', 
            'autoreply_saas_free', 'auto_reply_free_plan', 'autoresponder_free_tickets', 'autoresponder_gdpr',
            'autowork_account_blocked', 'autowork_account_locked', 'autowork_forgot_password', 
            'autowork_namesquatting', 'autowork_no_confirmation_email', 'autowork_notification_emails',
            'agent_identified_free_user', 'close_unmonitored_inbox', 'closed_unassociated_ticket', 
            'email_suppression_autochecked', 'free_customer', 'saas_account_access_issues_locked',
            'submitted_via_gitlab_email', 'verification_requested', 'stage-needsorg'
        )
),

processed_comments AS (
    SELECT
        ticket_id,
        LISTAGG(
            DISTINCT CASE 
                WHEN ticket_comment_body_text IS NOT NULL 
                THEN ticket_comment_id || ': ' || 
                    TRIM(
                        -- Step 7: Final cleanup - URLs and emails
                        REGEXP_REPLACE(
                            -- Step 6: Clean up multiple whitespace
                            REGEXP_REPLACE(
                                -- Step 5: Remove long numeric IDs (11+ digits)
                                REGEXP_REPLACE(
                                    -- Step 4: Remove Ruby file paths
                                    REGEXP_REPLACE(
                                        -- Step 3: Remove migration log lines
                                        REGEXP_REPLACE(
                                            -- Step 2: Remove GitLab file paths  
                                            REGEXP_REPLACE(
                                                -- Step 1: Remove email signatures and footers
                                                REGEXP_REPLACE(
                                                    ticket_comment_body_text,
                                                    '_{5,}[^_]*_{5,}|Viele Grüße[\\s\\S]*?DE\\d+|Gesellschaft:[\\s\\S]*?USt\\.-IdNr\\. DE\\d+|Best Regards,[\\s\\S]*?GitLab Support[\\s\\S]*?doing!',
                                                    '', 1, 0, 'si'
                                                ),
                                                '/opt/gitlab/embedded/service/gitlab-rails[^\\s]*',
                                                '[GITLAB_PATH]', 1, 0, 'i'
                                            ),
                                            'main:\\s*--[^\\n]*',
                                            '', 1, 0, 'i'
                                        ),
                                        '/[\\w\\-\\./]+\\.rb:\\d+',
                                        '[PATH]', 1, 0, 'i'
                                    ),
                                    '\\b\\d{11,}\\b',
                                    '[ID]', 1, 0, 'i'
                                ),
                                '\\s+', 
                                ' ', 1, 0, 'i'
                            ),
                            'https?://[^\\s]+|www\\.[^\\s]+',
                            '[URL]', 1, 0, 'i'
                        )
                    )
                ELSE NULL
            END, 
            '\n\n'
        ) AS comments
    FROM ticket_comments
    GROUP BY ticket_id
),

aggregated_tags AS (
    SELECT
        ticket_id,
        NULLIF(
            LISTAGG(DISTINCT tag_name, ', '), ''
        ) AS remove_tags
    FROM ticket_tags
    GROUP BY ticket_id
)

SELECT
    td.ticket_id,
    td.ticket_subject,
    td.ticket_description,
    COALESCE(at.remove_tags, NULL) AS remove_tags,
    pc.comments
FROM ticket_data td
LEFT JOIN processed_comments pc
    ON td.ticket_id = pc.ticket_id
LEFT JOIN aggregated_tags at
    ON td.ticket_id = at.ticket_id
WHERE at.remove_tags IS NULL  -- Only include tickets without the filtered tags
    AND (td.ticket_description IS NOT NULL OR LENGTH(COALESCE(pc.comments, '')) > 0)