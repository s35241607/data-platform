-- stg_erp__warehouses.sql
-- 粒度：每個倉庫（一行 = 一個 warehouse）
WITH source AS (
    SELECT * FROM {{ source('erp', 'warehouses') }}
)

SELECT
    warehouse_id,
    warehouse_code,
    warehouse_name,
    COALESCE(location, 'Unknown') AS location,
    is_active,
    created_at
FROM source
