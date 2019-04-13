WITH usage_data_unpacked AS (

    SELECT *
    FROM emilie_scratch_analytics.pings_usage_data_unpacked
    WHERE instance_id IN ('a4bcf0e29a258b6b7fe2bdd67d2b7791')--, '38a9049871a4e2a431326b971d721d6a', '0c511b577064d2ff1e9e56e677be4a00')
    --GROUP BY 1 ORDER BY 2 DESC

), xf as (
SELECT DATE_ACTUAL, unique_id, instance_id, active_user_count, web_hooks, protected_branches,
		lag(ping_date) OVER (PARTITION BY instance_id ORDER BY ping_date) AS last_ping_date,
		DATEDIFF(day, last_ping_date, ping_date) as ping_diff,
       protected_branches - lag(protected_branches) OVER (PARTITION BY instance_id ORDER BY ping_date) as new_branches,
       new_branches/ping_diff as average_per_day
FROM analytics.date_details
LEFT JOIN usage_data_unpacked
ON date_details.DATE_ACTUAL = usage_data_unpacked.ping_date
WHERE DATE_ACTUAL > '2017-06-03'
ORDER BY DATE_ACTUAL

)
SELECT *, lead(average_per_day) ignore nulls over (order by date_actual)
FROM xf
ORDER BY 1