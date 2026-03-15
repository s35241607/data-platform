-- stg_erp__products.sql
-- 粒度：每個產品（一行 = 一個 product）
WITH source AS (
    SELECT * FROM {{ source('erp', 'products') }}
),

categories AS (
    SELECT
        category_id,
        category_code,
        category_name,
        parent_id
    FROM {{ source('erp', 'product_categories') }}
),

parent_categories AS (
    SELECT
        c.category_id,
        c.category_code,
        c.category_name,
        COALESCE(p.category_code, c.category_code) AS parent_category_code,
        COALESCE(p.category_name, c.category_name) AS parent_category_name
    FROM categories AS c
    LEFT JOIN categories AS p ON c.parent_id = p.category_id
)

SELECT
    s.product_id,
    s.product_code,
    s.product_name,
    s.category_id,
    COALESCE(pc.category_code, 'Unknown')           AS category_code,
    COALESCE(pc.category_name, 'Unknown')           AS category_name,
    COALESCE(pc.parent_category_code, 'Unknown')    AS parent_category_code,
    COALESCE(pc.parent_category_name, 'Unknown')    AS parent_category_name,
    s.primary_supplier_id,
    COALESCE(s.unit_of_measure, 'PCS')              AS unit_of_measure,
    s.unit_price,
    COALESCE(s.standard_cost, 0)                    AS standard_cost,
    s.lead_time_days,
    s.min_order_qty,
    s.reorder_point,
    s.reorder_qty,
    s.is_active,
    COALESCE(s.description, '')                     AS description,
    s.created_at,
    s.updated_at
FROM source AS s
LEFT JOIN parent_categories AS pc ON s.category_id = pc.category_id
