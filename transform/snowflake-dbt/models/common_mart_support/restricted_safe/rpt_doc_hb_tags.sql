{{ config(materialized='table') }}

{{ simple_cte([
  ('ticket_tag', 'ticket_tag'),
  ('ticket', 'ticket')
]) }},

doc_hb_ticket_tags AS (
-- Step 1: Get ticket tags from tags table, focus on those starting with 'doc_' or 'hb_'
   SELECT
        tt.tag,
        COUNT(DISTINCT t.id) AS count,
        LISTAGG(t.id, ',') WITHIN GROUP (
            ORDER BY t.id
        ) AS ticket_ids
    FROM ticket AS t
    JOIN ticket_tag AS tt ON t.id = tt.ticket_id
    WHERE (
            tt.tag ILIKE 'doc_%'
            OR tt.tag ILIKE '%hb_%'
        )
    GROUP BY tt.tag
    ORDER BY count DESC),


-- Step 2: Get ticket stage when doc or hb was linked 