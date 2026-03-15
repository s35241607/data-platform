-- dim_customers.sql
-- 粒度：每位客戶（一行 = 一個 customer）
{{
    config(materialized='table')
}}

WITH customers AS (
    SELECT * FROM {{ ref('stg_erp__customers') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['customer_id']) }} AS customer_sk,
    customer_id,
    customer_code,
    company_name,
    contact_name,
    contact_email,
    contact_phone,
    country,
    region,
    city,
    customer_tier,
    credit_limit,
    payment_term_days,
    is_active,
    created_at,
    updated_at
FROM customers
