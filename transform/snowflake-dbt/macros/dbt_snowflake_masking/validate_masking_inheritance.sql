{%- macro validate_masking_inheritance() -%}
{# This macro checks for missing masking policies based on upstream models #}

{% if execute %}
  {% set current_model_name = model.name %}
  {% set model_node = model %}
  
  {# Get direct masking policies from current model #}
  {% set direct_masks = {} %}
  {% for col_name, col in model_node.columns.items() %}
    {% if col.meta and col.meta['masking_policy'] %}
      {% do direct_masks.update({col_name.upper(): col.meta['masking_policy']}) %}
    {% endif %}
  {% endfor %}
  
  {# Process dependencies #}
  {% set missing_masks = [] %}
  {% for dep_node_id in model_node.depends_on.nodes %}
    {% if dep_node_id in graph.nodes %}
      {% set dep_node = graph.nodes[dep_node_id] %}
      
      {% if dep_node.resource_type == 'model' %}
        {# Check columns in upstream model #}
        {% for up_col_name, up_col in dep_node.columns.items() %}
          {% if up_col.meta and up_col.meta['masking_policy'] %}
            {# Check if column exists in current model #}
            {% if up_col_name in model_node.columns %}
              {# Check if it has masking in current model #}
              {% if up_col_name.upper() not in direct_masks %}
                {% do missing_masks.append({
                  "column_name": up_col_name,
                  "upstream_model": dep_node.name,
                  "policy_name": up_col.meta['masking_policy']
                }) %}
              {% endif %}
            {% else %}
              {# Alternative check: Look for column in compiled SQL #}
              {% set model_sql = model_node.compiled_sql|default(model_node.raw_sql)|lower %}
              {% if up_col_name|lower in model_sql %}
                {% do missing_masks.append({
                  "column_name": up_col_name,
                  "upstream_model": dep_node.name,
                  "policy_name": up_col.meta['masking_policy'],
                  "note": "Column exists in SQL but is not defined in schema"
                }) %}
              {% endif %}
            {% endif %}
          {% endif %}
        {% endfor %}
      {% endif %}
    {% endif %}
  {% endfor %}
  
  {# Raise error if any columns need masking #}
  {% if missing_masks|length > 0 %}
    {% set error_msg %}
ERROR: The following columns in model "{{ current_model_name }}" need masking policies because they are masked in upstream models:
{% for missing in missing_masks %}
  - Column "{{ missing.column_name }}" should have masking policy "{{ missing.policy_name }}" (inherited from {{ missing.upstream_model }}){% if missing.note %} - {{ missing.note }}{% endif %}
{% endfor %}
Add appropriate masking policies to these columns in your schema.yml file.
    {% endset %}
    
    {% do exceptions.raise_compiler_error(error_msg) %}
  {% endif %}
{% endif %}

{%- endmacro -%}