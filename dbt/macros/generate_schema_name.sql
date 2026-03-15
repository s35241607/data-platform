-- generate_schema_name.sql
-- Custom macro to control schema naming in dbt.
-- By default dbt appends <target_schema>_<custom_schema>.
-- This overrides that behavior to use the custom schema name directly
-- (no prefix), unless no custom schema is specified.

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
