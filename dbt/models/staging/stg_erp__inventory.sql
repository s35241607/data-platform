-- stg_erp__inventory.sql
-- 粒度：每個產品 × 每個倉庫（一行 = 一筆庫存）
WITH source AS (
    SELECT * FROM {{ source('erp', 'inventory') }}
)

SELECT
    inventory_id,
    product_id,
    warehouse_id,
    quantity_on_hand,
    quantity_reserved,
    quantity_in_transit,
    COALESCE(quantity_available, quantity_on_hand - quantity_reserved) AS quantity_available,
    last_updated_at
FROM source
