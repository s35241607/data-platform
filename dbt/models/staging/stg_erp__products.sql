-- stg_erp__products.sql
-- Staging model for ERP products with category join

with source_products as (
    select * from {{ source('erp', 'products') }}
),

source_categories as (
    select * from {{ source('erp', 'product_categories') }}
),

renamed as (
    select
        -- ids
        p.product_id::uuid                  as product_id,
        p.product_code,
        p.category_id::int                  as category_id,

        -- attributes
        p.product_name,
        c.category_code,
        c.category_name,
        p.unit_of_measure,
        p.description,

        -- metrics
        p.unit_price::numeric(15, 4)        as unit_price,
        p.cost_price::numeric(15, 4)        as cost_price,

        -- derived
        case
            when p.cost_price > 0
            then round((p.unit_price - p.cost_price) / p.cost_price, 4)
            else null
        end                                 as gross_margin_pct,

        -- booleans
        p.is_active::boolean                as is_active,

        -- timestamps
        p.created_at::timestamptz           as created_at,
        p.updated_at::timestamptz           as updated_at
    from source_products p
    left join source_categories c using (category_id)
)

select * from renamed
