-- fct_inventory_daily.sql
-- 粒度：每天 × 每產品 × 每倉庫（Periodic Snapshot）
-- 類型：Periodic Snapshot Fact
-- 由於目前 inventory 表為即時狀態，此模型每天捕捉一次快照
{{
    config(
        materialized='incremental',
        unique_key=['snapshot_date_id', 'product_id', 'warehouse_id'],
        on_schema_change='sync_all_columns'
    )
}}

WITH inventory_snapshot AS (
    SELECT * FROM {{ ref('int_inventory_snapshot') }}
),

products AS (
    SELECT product_id, product_sk, product_code, product_name FROM {{ ref('dim_products') }}
),

warehouses AS (
    SELECT warehouse_id, warehouse_sk FROM {{ ref('dim_warehouses') }}
),

today AS (
    SELECT CURRENT_DATE AS snapshot_date
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['inv.product_id', 'inv.warehouse_id', 'today.snapshot_date']) }} AS inventory_snapshot_key,
    TO_CHAR(today.snapshot_date, 'YYYYMMDD')::INT           AS snapshot_date_id,
    today.snapshot_date,
    inv.product_id,
    p.product_sk,
    inv.warehouse_id,
    wh.warehouse_sk,
    -- Facts（庫存量）
    inv.quantity_on_hand,
    inv.quantity_reserved,
    inv.quantity_in_transit,
    inv.quantity_available,
    -- 計算指標
    inv.inventory_value,
    inv.stock_status,
    inv.needs_reorder,
    inv.reorder_point,
    inv.reorder_qty,
    -- 衍生指標
    CASE
        WHEN inv.quantity_available > 0 AND inv.quantity_reserved > 0
        THEN ROUND(inv.quantity_reserved / (inv.quantity_available + inv.quantity_reserved), 4)
        ELSE 0
    END                                                     AS reservation_rate,
    inv.last_updated_at,
    NOW()                                                   AS inserted_at
FROM inventory_snapshot AS inv
CROSS JOIN today
LEFT JOIN products AS p         ON inv.product_id = p.product_id
LEFT JOIN warehouses AS wh      ON inv.warehouse_id = wh.warehouse_id
{% if is_incremental() %}
-- 只在今天的快照不存在時才插入，避免重複
WHERE NOT EXISTS (
    SELECT 1 FROM {{ this }} AS existing
    WHERE existing.product_id = inv.product_id
      AND existing.warehouse_id = inv.warehouse_id
      AND existing.snapshot_date = today.snapshot_date
)
{% endif %}
