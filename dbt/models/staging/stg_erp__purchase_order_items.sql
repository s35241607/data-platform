-- stg_erp__purchase_order_items.sql
-- 粒度：每筆採購明細行（一行 = 一個 PO × product 組合）
WITH source AS (
    SELECT * FROM {{ source('erp', 'purchase_order_items') }}
)

SELECT
    po_item_id,
    po_id,
    line_number,
    product_id,
    quantity_ordered,
    COALESCE(quantity_received, 0)                  AS quantity_received,
    quantity_ordered - COALESCE(quantity_received, 0) AS quantity_outstanding,
    unit_cost,
    COALESCE(line_amount,
        ROUND(quantity_ordered * unit_cost, 2)
    )                                               AS line_amount,
    -- 收料完成率（0~1）
    CASE
        WHEN quantity_ordered = 0 THEN NULL
        ELSE ROUND(COALESCE(quantity_received, 0) / quantity_ordered, 4)
    END                                             AS receipt_completion_rate,
    created_at,
    updated_at
FROM source
