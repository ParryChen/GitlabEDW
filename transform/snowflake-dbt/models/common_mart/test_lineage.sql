{{ simple_cte([
    ('namespace', 'dim_namespace'),
    ('project', 'dim_project'),
    ('plan','dim_plan'),
    ('dates', 'dim_date')
]) }}


select 1::int as one
