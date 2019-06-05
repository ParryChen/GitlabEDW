{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH zendesk_tickets AS (

  SELECT *
  FROM {{ref('zendesk_tickets')}}
  WHERE NOT zendesk_tickets.satisfaction_rating_score = 'unoffered' 
  AND NOT zendesk_tickets.satisfaction_rating_score = 'offered'


)

SELECT *
FROM zendesk_tickets
