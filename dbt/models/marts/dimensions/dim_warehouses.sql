-- dim_warehouses.sql
-- 粒度：每個倉庫（一行 = 一個 warehouse）
{{
    config(materialized='table')
}}

WITH warehouses AS (
    SELECT * FROM {{ ref('stg_erp__warehouses') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['warehouse_id']) }} AS warehouse_sk,
    warehouse_id,
    warehouse_code,
    warehouse_name,
    location,
    is_active,
    created_at
FROM warehouses
