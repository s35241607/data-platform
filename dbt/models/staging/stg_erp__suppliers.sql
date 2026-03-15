-- stg_erp__suppliers.sql
-- 粒度：每位供應商（一行 = 一個 supplier）
WITH source AS (
    SELECT * FROM {{ source('erp', 'suppliers') }}
)

SELECT
    supplier_id,
    supplier_code,
    supplier_name,
    COALESCE(contact_name, 'Unknown')    AS contact_name,
    COALESCE(contact_email, 'Unknown')   AS contact_email,
    COALESCE(contact_phone, 'Unknown')   AS contact_phone,
    COALESCE(country, 'Unknown')         AS country,
    COALESCE(city, 'Unknown')            AS city,
    COALESCE(address, '')                AS address,
    COALESCE(tax_id, '')                 AS tax_id,
    payment_term_days,
    supplier_tier::TEXT                  AS supplier_tier,
    lead_time_days,
    is_active,
    COALESCE(notes, '')                  AS notes,
    created_at,
    updated_at
FROM source
