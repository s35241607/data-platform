-- fct_orders.sql
-- 粒度：每筆銷售訂單（一行 = 一張訂單）
-- 類型：Transaction Fact
{{
    config(
        materialized='incremental',
        unique_key='order_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH orders AS (
    SELECT * FROM {{ ref('stg_erp__orders') }}
    {% if is_incremental() %}
    WHERE updated_at > (SELECT MAX(updated_at) FROM {{ this }})
    {% endif %}
),

customers AS (
    SELECT customer_id, customer_sk FROM {{ ref('dim_customers') }}
),

order_items_agg AS (
    SELECT
        order_id,
        COUNT(*)                        AS line_count,
        SUM(quantity)                   AS total_qty,
        SUM(line_amount)                AS total_line_amount,
        SUM(quantity * standard_cost)   AS total_standard_cost
    FROM {{ ref('stg_erp__order_items') }}
    GROUP BY order_id
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['o.order_id']) }}  AS order_sk,
    o.order_id,
    o.order_number,
    o.customer_id,
    c.customer_sk,
    -- Date FKs (role-playing dim_date)
    TO_CHAR(o.order_date, 'YYYYMMDD')::INT                AS order_date_id,
    TO_CHAR(o.required_date, 'YYYYMMDD')::INT             AS required_date_id,
    TO_CHAR(o.promised_date, 'YYYYMMDD')::INT             AS promised_date_id,
    TO_CHAR(o.shipped_date, 'YYYYMMDD')::INT              AS shipped_date_id,
    TO_CHAR(o.delivered_date, 'YYYYMMDD')::INT            AS delivered_date_id,
    TO_CHAR(o.payment_due_date, 'YYYYMMDD')::INT          AS payment_due_date_id,
    -- Degenerate dimensions
    o.status,
    o.payment_status,
    o.sales_rep,
    o.sales_channel,
    o.delivery_term,
    o.currency,
    o.exchange_rate,
    -- Facts (量化指標)
    o.subtotal,
    o.discount_amount,
    o.tax_amount,
    o.shipping_amount,
    o.total_amount,
    oi.line_count,
    oi.total_qty,
    COALESCE(oi.total_standard_cost, 0)                   AS total_standard_cost,
    -- 毛利計算
    o.total_amount - COALESCE(oi.total_standard_cost, 0)  AS gross_profit,
    CASE
        WHEN o.total_amount > 0
        THEN ROUND((o.total_amount - COALESCE(oi.total_standard_cost, 0)) / o.total_amount, 4)
        ELSE NULL
    END                                                   AS gross_margin_rate,
    -- 交期指標
    CASE
        WHEN o.delivered_date IS NULL OR o.required_date IS NULL THEN NULL
        WHEN o.delivered_date <= o.required_date THEN TRUE
        ELSE FALSE
    END                                                   AS is_on_time_delivery,
    CASE
        WHEN o.delivered_date IS NULL OR o.required_date IS NULL THEN NULL
        ELSE o.delivered_date - o.required_date
    END                                                   AS delivery_delay_days,
    o.created_at,
    o.updated_at
FROM orders AS o
LEFT JOIN customers AS c
    ON o.customer_id = c.customer_id
LEFT JOIN order_items_agg AS oi
    ON o.order_id = oi.order_id
