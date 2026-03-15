-- int_purchase_orders_enriched.sql
-- 粒度：每筆採購單（含供應商資訊與交期績效指標）
{{
    config(materialized='ephemeral')
}}

WITH purchase_orders AS (
    SELECT * FROM {{ ref('stg_erp__purchase_orders') }}
),

purchase_order_items_agg AS (
    SELECT
        po_id,
        COUNT(*)                                        AS line_count,
        SUM(quantity_ordered)                           AS total_qty_ordered,
        SUM(quantity_received)                          AS total_qty_received,
        SUM(line_amount)                                AS total_line_amount,
        AVG(receipt_completion_rate)                    AS avg_receipt_rate
    FROM {{ ref('stg_erp__purchase_order_items') }}
    GROUP BY po_id
),

suppliers AS (
    SELECT * FROM {{ ref('stg_erp__suppliers') }}
)

SELECT
    po.po_id,
    po.po_number,
    po.supplier_id,
    sup.supplier_code,
    sup.supplier_name,
    sup.supplier_tier,
    sup.lead_time_days                                  AS supplier_lead_time_days,
    po.buyer,
    po.po_date,
    po.expected_date,
    po.actual_date,
    po.po_status,
    po.currency,
    po.exchange_rate,
    po.payment_term_days,
    po.subtotal,
    po.tax_amount,
    po.total_amount,
    po.is_on_time_delivery,
    po.delivery_delay_days,
    -- 從採購單明細聚合
    poi.line_count,
    poi.total_qty_ordered,
    poi.total_qty_received,
    ROUND(poi.avg_receipt_rate, 4)                      AS receipt_completion_rate,
    po.created_at,
    po.updated_at
FROM purchase_orders AS po
LEFT JOIN suppliers AS sup
    ON po.supplier_id = sup.supplier_id
LEFT JOIN purchase_order_items_agg AS poi
    ON po.po_id = poi.po_id
