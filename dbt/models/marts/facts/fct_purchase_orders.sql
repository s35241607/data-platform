-- fct_purchase_orders.sql
-- 粒度：每筆採購單（一行 = 一張 PO）
-- 類型：Transaction Fact
{{
    config(
        materialized='incremental',
        unique_key='po_id',
        on_schema_change='sync_all_columns'
    )
}}

WITH pos AS (
    SELECT * FROM {{ ref('int_purchase_orders_enriched') }}
    {% if is_incremental() %}
    WHERE updated_at > (SELECT MAX(updated_at) FROM {{ this }})
    {% endif %}
),

suppliers AS (
    SELECT supplier_id, supplier_sk FROM {{ ref('dim_suppliers') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['pos.po_id']) }}   AS po_sk,
    pos.po_id,
    pos.po_number,
    pos.supplier_id,
    sup.supplier_sk,
    -- Date FKs (role-playing dim_date)
    TO_CHAR(pos.po_date, 'YYYYMMDD')::INT                  AS po_date_id,
    TO_CHAR(pos.expected_date, 'YYYYMMDD')::INT            AS expected_date_id,
    TO_CHAR(pos.actual_date, 'YYYYMMDD')::INT              AS actual_date_id,
    -- Degenerate dimensions
    pos.po_status,
    pos.buyer,
    pos.currency,
    pos.exchange_rate,
    pos.payment_term_days,
    -- Facts
    pos.subtotal,
    pos.tax_amount,
    pos.total_amount,
    pos.line_count,
    pos.total_qty_ordered,
    pos.total_qty_received,
    pos.receipt_completion_rate,
    -- 交期績效
    pos.is_on_time_delivery,
    pos.delivery_delay_days,
    pos.supplier_tier,
    pos.supplier_lead_time_days,
    pos.created_at,
    pos.updated_at
FROM pos
LEFT JOIN suppliers AS sup
    ON pos.supplier_id = sup.supplier_id
