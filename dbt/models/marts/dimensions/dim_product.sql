-- dim_product.sql
-- Kimball dimension: Product with category hierarchy

with products as (
    select * from {{ ref('stg_erp__products') }}
),

final as (
    select
        -- surrogate key
        {{ dbt_utils.generate_surrogate_key(['product_id']) }}
                                        as product_sk,

        -- natural key
        product_id,
        product_code,

        -- descriptive attributes
        product_name,
        category_id,
        category_code,
        category_name,
        unit_of_measure,
        description,

        -- pricing
        unit_price,
        cost_price,
        gross_margin_pct,

        -- flags
        is_active,

        -- audit
        created_at,
        updated_at,
        current_timestamp               as dw_updated_at
    from products
)

select * from final
