-- fct_orders.sql
-- Kimball fact table: Sales Orders
-- Grain: one row per order

with orders as (
    select * from {{ ref('stg_erp__orders') }}
),

dim_customer as (
    select customer_sk, customer_id
    from {{ ref('dim_customer') }}
),

dim_date_order as (
    select date_id, full_date
    from {{ ref('dim_date') }}
),

dim_date_required as (
    select date_id, full_date
    from {{ ref('dim_date') }}
),

dim_date_shipped as (
    select date_id, full_date
    from {{ ref('dim_date') }}
),

order_item_agg as (
    select
        order_id,
        count(*)                        as line_item_count,
        sum(quantity)                   as total_quantity
    from {{ ref('stg_erp__order_items') }}
    group by order_id
),

final as (
    select
        -- surrogate key
        {{ dbt_utils.generate_surrogate_key(['o.order_id']) }}
                                        as order_sk,

        -- dimension foreign keys
        dc.customer_sk,
        dd_order.date_id                as order_date_id,
        dd_required.date_id             as required_date_id,
        dd_shipped.date_id              as shipped_date_id,

        -- degenerate dimension (natural key on the fact)
        o.order_id,
        o.order_number,

        -- attributes
        o.status,
        o.sales_rep,
        o.shipping_method,
        o.currency,
        o.exchange_rate,

        -- measures
        o.subtotal,
        o.discount_amount,
        o.tax_amount,
        o.shipping_amount,
        o.total_amount,
        coalesce(oia.line_item_count, 0) as line_item_count,
        coalesce(oia.total_quantity, 0)  as total_quantity,

        -- audit
        o.created_at,
        o.updated_at
    from orders o
    left join dim_customer dc
        on o.customer_id = dc.customer_id
    left join dim_date_order dd_order
        on o.order_date = dd_order.full_date
    left join dim_date_required dd_required
        on o.required_date = dd_required.full_date
    left join dim_date_shipped dd_shipped
        on o.shipped_date = dd_shipped.full_date
    left join order_item_agg oia
        on o.order_id = oia.order_id
)

select * from final
