-- stg_erp__order_items.sql
-- Staging model for ERP order line items

with source as (
    select * from {{ source('erp', 'order_items') }}
),

renamed as (
    select
        -- ids
        order_item_id::uuid                 as order_item_id,
        order_id::uuid                      as order_id,
        product_id::uuid                    as product_id,
        line_number::int                    as line_number,

        -- metrics
        quantity::numeric(15, 4)            as quantity,
        unit_price::numeric(15, 4)          as unit_price,
        discount_pct::numeric(5, 4)         as discount_pct,
        line_total::numeric(15, 2)          as line_total,

        -- derived
        unit_price * quantity               as extended_price,
        unit_price * quantity * discount_pct as discount_amount,

        -- timestamps
        created_at::timestamptz             as created_at
    from source
)

select * from renamed
