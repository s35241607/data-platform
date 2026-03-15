-- dim_suppliers.sql
-- 粒度：每位供應商（一行 = 一個 supplier）
{{
    config(materialized='table')
}}

WITH suppliers AS (
    SELECT * FROM {{ ref('stg_erp__suppliers') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['supplier_id']) }} AS supplier_sk,
    supplier_id,
    supplier_code,
    supplier_name,
    contact_name,
    contact_email,
    contact_phone,
    country,
    city,
    supplier_tier,
    payment_term_days,
    lead_time_days,
    is_active,
    created_at,
    updated_at
FROM suppliers
