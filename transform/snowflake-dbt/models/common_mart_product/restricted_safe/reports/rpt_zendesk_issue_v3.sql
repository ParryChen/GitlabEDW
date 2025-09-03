-- The SQL Melissa already uses as part of the process: ordering issues by ticket count, then using that issue ID to pull the respective issue data
SELECT
  tt.tag,
  COUNT(DISTINCT t.id) AS count,
  LISTAGG (t.id, ',') WITHIN GROUP (
    ORDER BY
      t.id
  ) AS ticket_ids
FROM
  ticket AS t
  JOIN ticket_tag AS tt 
  ON t.id = tt.ticket_id
  -- A: Recommend keeping the JOIN on a different line from ON 
  -- A: Recommend keeping the names of these without an alias, since they are short anyways
WHERE
  t.created_at BETWEEN $start_date
  AND $end_date
  AND (
    tt.tag ILIKE '%_mergerequests_%'
    OR tt.tag ILIKE '%_issues_%'
  )
  AND (
    tt.tag ILIKE '%gitlab-com%'
    OR tt.tag ILIKE '%gitlab-org%'
  )
GROUP BY
  tt.tag
ORDER BY
  count DESC