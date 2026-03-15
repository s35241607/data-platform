-- int_goods_receipts_enriched.sql
-- 粒度：每筆收貨單明細（含到貨差異與品質指標）
{{
    config(materialized='ephemeral')
}}

WITH gr_items AS (
    SELECT * FROM {{ ref('stg_erp__goods_receipt_items') }}
),

goods_receipts AS (
    SELECT * FROM {{ ref('stg_erp__goods_receipts') }}
),

po_items AS (
    SELECT * FROM {{ ref('stg_erp__purchase_order_items') }}
),

purchase_orders AS (
    SELECT * FROM {{ ref('stg_erp__purchase_orders') }}
)

SELECT
    gri.gr_item_id,
    gri.gr_id,
    gr.gr_number,
    gr.po_id,
    po.po_number,
    po.supplier_id,
    po.po_date,
    gr.receipt_date,
    gr.warehouse_id,
    gr.gr_status,
    gri.po_item_id,
    gri.line_number,
    gri.product_id,
    poi.quantity_ordered,
    gri.quantity_received,
    gri.quantity_accepted,
    gri.quantity_rejected,
    gri.unit_cost,
    gri.accepted_amount,
    gri.acceptance_rate,
    gri.has_rejection,
    -- 超收/短收量（正數 = 超收，負數 = 短收）
    gri.quantity_received - poi.quantity_ordered        AS qty_variance,
    -- 超收/短收率
    CASE
        WHEN poi.quantity_ordered = 0 THEN NULL
        ELSE ROUND((gri.quantity_received - poi.quantity_ordered) / poi.quantity_ordered, 4)
    END                                                 AS qty_variance_rate,
    gr.created_at
FROM gr_items AS gri
LEFT JOIN goods_receipts AS gr
    ON gri.gr_id = gr.gr_id
LEFT JOIN po_items AS poi
    ON gri.po_item_id = poi.po_item_id
LEFT JOIN purchase_orders AS po
    ON gr.po_id = po.po_id
