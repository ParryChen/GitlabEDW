
{% macro sfdc_id_15_to_18(id_list) %}

    {% for input_id in id_list %}

        {{ gitlab_dw.sfdc_individual(input_id) }}

    {% endfor %}

{% endmacro %}


{% macro sfdc_individual(input_id) %}

    {% if input_id|length != 15 %}

        {{ return(input_id) }}

    {% endif %}

    {{ log(input_id ~ " this is the input_id") }}

    {% set input_list = input_id|list %}

    {% set option_list = ["A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z","0","1","2","3","4","5"] %}

    {% set finalsuffix = {'suffix': ''} %}

    {% set flagsvalues = {'flags': 0 } %}

    {% set ascii_table = ["A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z"] %}

    {% for i in range(0, 3) %}

        {% set flags = 0 %}

        {% for j in range(0, 5) %}

              {% set splice = i * 5 + j %}

              {% if input_list[splice] in ascii_table %}

                  {% set flags = flags + (2 ** j) %}

              {% endif %}

              {% set dummy_ = flagsvalues.update({'flags': flags}) %}

        {% endfor %}

            {{ log(option_list[flagsvalues['flags']] ~ " This is the flag value") }}
            {{ log(finalsuffix['suffix'] ~ " This is the current suffix") }}

        {% set suffix = option_list[flagsvalues['flags']] %}

        {% set curr_suffix = finalsuffix['suffix'] %}

        {% set new_suffix = curr_suffix ~ suffix %}

        {% set dummy_ = finalsuffix.update({'suffix': new_suffix}) %}

            {{ log(finalsuffix['suffix'] ~ " This is the updated suffix") }}

    {% endfor %}

        {{ log(input_id ~ finalsuffix['suffix']) }}

    {% set final_value = input_id ~ finalsuffix['suffix'] %}

        {{final_value}}

   {# {{ return(final_value|string) }} #}

{% endmacro %}