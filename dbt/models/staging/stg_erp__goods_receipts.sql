-- stg_erp__goods_receipts.sql
-- 粒度：每張收貨單（一行 = 一張 GRN）
WITH source AS (
    SELECT * FROM {{ source('erp', 'goods_receipts') }}
)

SELECT
    gr_id,
    gr_number,
    po_id,
    warehouse_id,
    receipt_date,
    status::TEXT                    AS gr_status,
    COALESCE(received_by, 'Unknown') AS received_by,
    COALESCE(notes, '')             AS notes,
    created_at,
    updated_at
FROM source
