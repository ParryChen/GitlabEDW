WITH zendesk_tickets_base AS (
  SELECT *
  FROM {{ref('zendesk_tickets')}}
), zendesk_org_base AS(
  SELECT *
  FROM {{ref('zendesk_organizations')}}
)

SELECT  zendesk_tickets_base.priority as priority,
        zendesk_tickets_base.status as status,
        zendesk_org_base.market_segment as market,
        COUNT(*) AS total
FROM zendesk_tickets_base
JOIN zendesk_org_base
  ON zendesk_tickets_base.organization_id = zendesk_org_base.organization_id
WHERE zendesk_tickets_base.priority IS NOT NULL
GROUP BY 1,2,3
ORDER BY 1,2,3