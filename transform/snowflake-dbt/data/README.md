### ping_metrics_to_stage_mapping_data.csv
The pings_metrics_to_stage_mapping_data.csv maps usage ping fields to different value and team stages. See https://about.gitlab.com/handbook/product/categories/#hierarchy for more information about stages. If the stage is `ignored` it was determined that they are not part of any stage or there is no relevant data. See https://gitlab.com/gitlab-org/telemetry/issues/18 for more context.

### internal_namespaces.csv
This is a list of namespace_ids that are internal to teams inside GitLab Inc. This data is useful for filtering out activity that is coming from teams internally within GitLab.
