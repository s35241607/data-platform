-- stg_erp__orders.sql
-- Staging model for ERP orders

with source as (
    select * from {{ source('erp', 'orders') }}
),

renamed as (
    select
        -- ids
        order_id::uuid                      as order_id,
        order_number,
        customer_id::uuid                   as customer_id,

        -- dates
        order_date::date                    as order_date,
        required_date::date                 as required_date,
        shipped_date::date                  as shipped_date,

        -- attributes
        status,
        sales_rep,
        shipping_method,
        shipping_address,
        currency,
        notes,

        -- metrics
        exchange_rate::numeric(10, 6)       as exchange_rate,
        subtotal::numeric(15, 2)            as subtotal,
        discount_amount::numeric(15, 2)     as discount_amount,
        tax_amount::numeric(15, 2)          as tax_amount,
        shipping_amount::numeric(15, 2)     as shipping_amount,
        total_amount::numeric(15, 2)        as total_amount,

        -- derived
        case
            when status in ('delivered', 'shipped', 'processing', 'confirmed')
            then true
            else false
        end                                 as is_active_order,

        -- timestamps
        created_at::timestamptz             as created_at,
        updated_at::timestamptz             as updated_at
    from source
)

select * from renamed
