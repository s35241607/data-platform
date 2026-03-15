-- stg_erp__purchase_orders.sql
-- 粒度：每筆採購單（一行 = 一張 PO）
WITH source AS (
    SELECT * FROM {{ source('erp', 'purchase_orders') }}
)

SELECT
    po_id,
    po_number,
    supplier_id,
    COALESCE(buyer, 'Unknown')              AS buyer,
    order_date                              AS po_date,
    expected_date,
    actual_date,
    status::TEXT                            AS po_status,
    currency,
    exchange_rate,
    payment_term_days,
    subtotal,
    tax_amount,
    total_amount,
    COALESCE(notes, '')                     AS notes,
    -- 計算是否準時到貨
    CASE
        WHEN actual_date IS NULL THEN NULL
        WHEN actual_date <= expected_date   THEN TRUE
        ELSE FALSE
    END                                     AS is_on_time_delivery,
    -- 交期延遲天數（正數 = 延遲，負數 = 提早）
    CASE
        WHEN actual_date IS NULL OR expected_date IS NULL THEN NULL
        ELSE actual_date - expected_date
    END                                     AS delivery_delay_days,
    created_at,
    updated_at
FROM source
