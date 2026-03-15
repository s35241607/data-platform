-- stg_erp__order_items.sql
-- 粒度：每筆訂單明細行（一行 = 一個 order × product 組合）
WITH source AS (
    SELECT * FROM {{ source('erp', 'order_items') }}
)

SELECT
    order_item_id,
    order_id,
    line_number,
    product_id,
    quantity,
    unit_price,
    COALESCE(standard_cost, 0)                      AS standard_cost,
    COALESCE(discount_pct, 0)                        AS discount_pct,
    COALESCE(line_amount,
        ROUND(quantity * unit_price * (1 - COALESCE(discount_pct, 0)), 2)
    )                                                AS line_amount,
    created_at
FROM source
