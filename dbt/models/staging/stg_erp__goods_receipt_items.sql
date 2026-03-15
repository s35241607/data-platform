-- stg_erp__goods_receipt_items.sql
-- 粒度：每筆收貨明細行（一行 = 一個 GRN × product 組合）
WITH source AS (
    SELECT * FROM {{ source('erp', 'goods_receipt_items') }}
)

SELECT
    gr_item_id,
    gr_id,
    po_item_id,
    line_number,
    product_id,
    quantity_received,
    quantity_accepted,
    COALESCE(quantity_rejected, 0)                  AS quantity_rejected,
    unit_cost,
    ROUND(quantity_accepted * unit_cost, 2)         AS accepted_amount,
    -- 驗收通過率
    CASE
        WHEN quantity_received = 0 THEN NULL
        ELSE ROUND(quantity_accepted / quantity_received, 4)
    END                                             AS acceptance_rate,
    -- 是否有退貨
    CASE WHEN COALESCE(quantity_rejected, 0) > 0 THEN TRUE ELSE FALSE END AS has_rejection,
    created_at
FROM source
