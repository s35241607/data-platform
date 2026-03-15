-- dim_products.sql
-- 粒度：每個產品（一行 = 一個 product）
{{
    config(materialized='table')
}}

WITH products AS (
    SELECT * FROM {{ ref('stg_erp__products') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['product_id']) }} AS product_sk,
    product_id,
    product_code,
    product_name,
    category_id,
    category_code,
    category_name,
    parent_category_code,
    parent_category_name,
    primary_supplier_id,
    unit_of_measure,
    unit_price,
    standard_cost,
    CASE
        WHEN standard_cost > 0 THEN ROUND((unit_price - standard_cost) / standard_cost, 4)
        ELSE NULL
    END                                 AS gross_margin_rate,
    lead_time_days,
    min_order_qty,
    reorder_point,
    reorder_qty,
    is_active,
    created_at,
    updated_at
FROM products
