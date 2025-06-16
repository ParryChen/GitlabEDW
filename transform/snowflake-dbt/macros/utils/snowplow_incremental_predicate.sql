{% macro snowplow_incremental_predicates() %}
  {% if var('incremental_backfill_date', none) is not none %}
    {{ return([
      "DBT_INTERNAL_DEST.derived_tstamp > '" + var('incremental_backfill_date') + "'",
      "DBT_INTERNAL_DEST.derived_tstamp <= dateadd(month, 1, '" + var('incremental_backfill_date') + "')"
    ]) }}
  {% else %}
    {{ return([]) }}
  {% endif %}
{% endmacro %}
