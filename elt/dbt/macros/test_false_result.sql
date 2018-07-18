{% macro test_false_result(input_id) %}

    {% for i in range(0, 3) %}

        {% for j in range(0, 5) %}

              {% set splice = i * 5 + j + 1 %}


              {% call statement('j_sub', fetch_result=True) %}
                SELECT ' ' || substr('{{input_id}}','{{splice}}',1)
              {% endcall %}


              {% set chr_results = load_result('j_sub') %}

                {{ log(chr_results~ " This is chr_results" ) }}

              {% set chr = chr_results['data'] %}

                {{ log(chr ~ " This is chr" ) }}

        {% endfor %}

    {% endfor %}

{% endmacro %}pytho