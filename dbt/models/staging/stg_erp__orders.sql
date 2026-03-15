-- stg_erp__orders.sql
-- 粒度：每筆銷售訂單（一行 = 一張訂單）
WITH source AS (
    SELECT * FROM {{ source('erp', 'orders') }}
)

SELECT
    order_id,
    order_number,
    customer_id,
    order_date,
    required_date,
    promised_date,
    shipped_date,
    delivered_date,
    status::TEXT                                AS status,
    payment_status::TEXT                        AS payment_status,
    payment_due_date,
    COALESCE(sales_rep, 'Unknown')              AS sales_rep,
    COALESCE(sales_channel, 'Unknown')          AS sales_channel,
    COALESCE(delivery_term, 'EXW')              AS delivery_term,
    COALESCE(shipping_method, 'Unknown')        AS shipping_method,
    COALESCE(shipping_address, '')              AS shipping_address,
    currency,
    exchange_rate,
    subtotal,
    COALESCE(discount_amount, 0)                AS discount_amount,
    tax_amount,
    COALESCE(shipping_amount, 0)                AS shipping_amount,
    total_amount,
    COALESCE(notes, '')                         AS notes,
    created_at,
    updated_at
FROM source
