-- fct_goods_receipts.sql
-- 粒度：每筆收貨單明細行（一行 = 一個 GRN × product）
-- 類型：Transaction Fact
{{
    config(
        materialized='incremental',
        unique_key='gr_item_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH gr_enriched AS (
    SELECT * FROM {{ ref('int_goods_receipts_enriched') }}
    {% if is_incremental() %}
    WHERE created_at > (SELECT MAX(created_at) FROM {{ this }})
    {% endif %}
),

suppliers AS (
    SELECT supplier_id, supplier_sk FROM {{ ref('dim_suppliers') }}
),

products AS (
    SELECT product_id, product_sk FROM {{ ref('dim_products') }}
),

warehouses AS (
    SELECT warehouse_id, warehouse_sk FROM {{ ref('dim_warehouses') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['gre.gr_item_id']) }}  AS gr_item_sk,
    gre.gr_item_id,
    gre.gr_id,
    gre.gr_number,
    gre.po_id,
    gre.po_number,
    gre.supplier_id,
    sup.supplier_sk,
    gre.product_id,
    p.product_sk,
    gre.warehouse_id,
    wh.warehouse_sk,
    -- Date FKs (role-playing dim_date)
    TO_CHAR(gre.receipt_date, 'YYYYMMDD')::INT              AS receipt_date_id,
    TO_CHAR(gre.po_date, 'YYYYMMDD')::INT                   AS po_date_id,
    -- Degenerate dimensions
    gre.gr_status,
    -- Facts
    gre.quantity_ordered,
    gre.quantity_received,
    gre.quantity_accepted,
    gre.quantity_rejected,
    gre.unit_cost,
    gre.accepted_amount,
    gre.acceptance_rate,
    gre.has_rejection,
    gre.qty_variance,
    gre.qty_variance_rate,
    gre.created_at
FROM gr_enriched AS gre
LEFT JOIN suppliers AS sup
    ON gre.supplier_id = sup.supplier_id
LEFT JOIN products AS p
    ON gre.product_id = p.product_id
LEFT JOIN warehouses AS wh
    ON gre.warehouse_id = wh.warehouse_id
