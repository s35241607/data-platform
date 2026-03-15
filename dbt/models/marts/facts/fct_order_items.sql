-- fct_order_items.sql
-- Kimball fact table: Order Line Items
-- Grain: one row per order line item

with order_items as (
    select * from {{ ref('stg_erp__order_items') }}
),

orders as (
    select
        order_id,
        order_sk,
        customer_sk,
        order_date_id,
        status
    from {{ ref('fct_orders') }}
),

dim_product as (
    select product_sk, product_id
    from {{ ref('dim_product') }}
),

dim_date as (
    select date_id, full_date
    from {{ ref('dim_date') }}
),

final as (
    select
        -- surrogate key
        {{ dbt_utils.generate_surrogate_key(['oi.order_item_id']) }}
                                        as order_item_sk,

        -- dimension foreign keys
        o.order_sk,
        o.customer_sk,
        dp.product_sk,
        o.order_date_id,

        -- degenerate dimensions
        oi.order_item_id,
        oi.order_id,
        oi.line_number,

        -- hierarchy (convenience denormalization)
        o.status                        as order_status,

        -- measures
        oi.quantity,
        oi.unit_price,
        oi.discount_pct,
        oi.extended_price,
        oi.discount_amount,
        oi.line_total,

        -- audit
        oi.created_at
    from order_items oi
    left join orders o
        on oi.order_id = o.order_id
    left join dim_product dp
        on oi.product_id = dp.product_id
)

select * from final
