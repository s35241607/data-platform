-- fct_purchase_order_items.sql
-- 粒度：每筆採購明細行（一行 = 一個 PO × product × line）
-- 類型：Transaction Fact
{{
    config(
        materialized='incremental',
        unique_key='po_item_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH po_items AS (
    SELECT * FROM {{ ref('stg_erp__purchase_order_items') }}
),

purchase_orders AS (
    SELECT
        po_id,
        po_sk,
        supplier_id,
        supplier_sk,
        po_date_id,
        po_status,
        buyer
    FROM {{ ref('fct_purchase_orders') }}
    {% if is_incremental() %}
    WHERE updated_at > (SELECT MAX(poi.updated_at) FROM {{ this }} AS poi)
    {% endif %}
),

products AS (
    SELECT product_id, product_sk, standard_cost AS product_standard_cost FROM {{ ref('dim_products') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['poi.po_item_id']) }}  AS po_item_sk,
    poi.po_item_id,
    poi.po_id,
    po.po_sk,
    poi.product_id,
    p.product_sk,
    po.supplier_id,
    po.supplier_sk,
    po.po_date_id,
    po.po_status,
    po.buyer,
    -- Degenerate dimensions
    poi.line_number,
    -- Facts
    poi.quantity_ordered,
    poi.quantity_received,
    poi.quantity_outstanding,
    poi.unit_cost,
    poi.line_amount,
    poi.receipt_completion_rate,
    -- 與標準成本的差異分析
    p.product_standard_cost,
    ROUND(poi.unit_cost - COALESCE(p.product_standard_cost, poi.unit_cost), 4) AS unit_cost_variance,
    CASE
        WHEN p.product_standard_cost > 0
        THEN ROUND((poi.unit_cost - p.product_standard_cost) / p.product_standard_cost, 4)
        ELSE NULL
    END                                                         AS cost_variance_rate,
    poi.created_at,
    poi.updated_at
FROM po_items AS poi
LEFT JOIN purchase_orders AS po
    ON poi.po_id = po.po_id
LEFT JOIN products AS p
    ON poi.product_id = p.product_id
