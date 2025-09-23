-- Create BACKUPS_S warehouse for backup operations
-- This warehouse provides better performance than BACKUPS_XS for backup tasks

create or replace warehouse BACKUPS_S
with
    warehouse_type='STANDARD'
    warehouse_size='Small'
    max_cluster_count=5
    min_cluster_count=1
    scaling_policy=STANDARD
    auto_suspend=300
    auto_resume=TRUE
    initially_suspended=TRUE
    enable_query_acceleration=FALSE
    query_acceleration_max_scale_factor=8
    max_concurrency_level=8
    statement_queued_timeout_in_seconds=0
    statement_timeout_in_seconds=43200
;

-- Grant usage to appropriate roles
grant usage on warehouse BACKUPS_S to role TRANSFORMER;
grant usage on warehouse BACKUPS_S to role SYSADMIN;
