-- stg_erp__customers.sql
-- 粒度：每位客戶（一行 = 一個 customer）
WITH source AS (
    SELECT * FROM {{ source('erp', 'customers') }}
)

SELECT
    customer_id,
    customer_code,
    company_name,
    COALESCE(contact_name, 'Unknown')  AS contact_name,
    COALESCE(contact_email, 'Unknown') AS contact_email,
    COALESCE(contact_phone, 'Unknown') AS contact_phone,
    COALESCE(country, 'Unknown')       AS country,
    COALESCE(region, 'Unknown')        AS region,
    COALESCE(city, 'Unknown')          AS city,
    COALESCE(address, '')              AS address,
    COALESCE(tax_id, '')               AS tax_id,
    customer_tier::TEXT                AS customer_tier,
    credit_limit,
    payment_term_days,
    is_active,
    created_at,
    updated_at
FROM source
