-- int_inventory_snapshot.sql
-- 粒度：每個產品 × 每個倉庫（含庫存狀態分類）
{{
    config(materialized='ephemeral')
}}

WITH inventory AS (
    SELECT * FROM {{ ref('stg_erp__inventory') }}
),

products AS (
    SELECT
        product_id,
        reorder_point,
        reorder_qty,
        min_order_qty,
        standard_cost
    FROM {{ ref('stg_erp__products') }}
)

SELECT
    inv.inventory_id,
    inv.product_id,
    inv.warehouse_id,
    inv.quantity_on_hand,
    inv.quantity_reserved,
    inv.quantity_in_transit,
    inv.quantity_available,
    p.reorder_point,
    p.reorder_qty,
    p.min_order_qty,
    p.standard_cost,
    -- 庫存總價值（在手 × 標準成本）
    ROUND(inv.quantity_on_hand * COALESCE(p.standard_cost, 0), 2) AS inventory_value,
    -- 庫存狀態分類
    CASE
        WHEN inv.quantity_available <= 0              THEN 'Out of Stock'
        WHEN inv.quantity_available <= p.reorder_point THEN 'Reorder Required'
        WHEN inv.quantity_available <= p.reorder_point * 1.5 THEN 'Low Stock'
        ELSE 'Normal'
    END                                               AS stock_status,
    -- 是否需要補貨
    CASE
        WHEN inv.quantity_available <= p.reorder_point THEN TRUE
        ELSE FALSE
    END                                               AS needs_reorder,
    inv.last_updated_at
FROM inventory AS inv
LEFT JOIN products AS p
    ON inv.product_id = p.product_id
