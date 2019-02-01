{% macro cast_data_types(data_maps) %}

      {% for field in data_maps %}
          {% if field['cast_type'] == 'hard'%}
            {{field['original_name']}} :: {{field['dtype']}}            as {{field['target_name']}} {% if not loop.last %},{%endif%}
          {% elif field['cast_type'] == 'soft'%}
            TRY_CAST({{field['original_name']}} as {{field['dtype']}})  as {{field['target_name']}} {% if not loop.last %},{%endif%}
          {% endif %}
      {% endfor %}

{% endmacro %}