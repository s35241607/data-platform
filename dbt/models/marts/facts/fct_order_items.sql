-- fct_order_items.sql
-- 粒度：每筆訂單明細行（一行 = 一個 order × product × line）
-- 類型：Transaction Fact
{{
    config(
        materialized='incremental',
        unique_key='order_item_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH order_items AS (
    SELECT * FROM {{ ref('stg_erp__order_items') }}
),

orders AS (
    SELECT
        order_id,
        order_sk,
        customer_id,
        customer_sk,
        order_date_id,
        status,
        sales_channel
    FROM {{ ref('fct_orders') }}
    {% if is_incremental() %}
    WHERE updated_at > (SELECT MAX(oi.created_at) FROM {{ this }} AS oi)
    {% endif %}
),

products AS (
    SELECT product_id, product_sk FROM {{ ref('dim_products') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['oi.order_item_id']) }}  AS order_item_sk,
    oi.order_item_id,
    oi.order_id,
    o.order_sk,
    oi.product_id,
    p.product_sk,
    o.customer_id,
    o.customer_sk,
    o.order_date_id,
    o.status,
    o.sales_channel,
    -- Degenerate dimensions
    oi.line_number,
    -- Facts
    oi.quantity,
    oi.unit_price,
    oi.standard_cost,
    oi.discount_pct,
    oi.line_amount,
    -- 毛利計算（明細層級）
    ROUND(oi.quantity * COALESCE(oi.standard_cost, 0), 2)               AS line_cost,
    oi.line_amount - ROUND(oi.quantity * COALESCE(oi.standard_cost, 0), 2) AS line_gross_profit,
    CASE
        WHEN oi.line_amount > 0
        THEN ROUND((oi.line_amount - ROUND(oi.quantity * COALESCE(oi.standard_cost, 0), 2)) / oi.line_amount, 4)
        ELSE NULL
    END                                                               AS line_margin_rate,
    oi.created_at
FROM order_items AS oi
LEFT JOIN orders AS o
    ON oi.order_id = o.order_id
LEFT JOIN products AS p
    ON oi.product_id = p.product_id
