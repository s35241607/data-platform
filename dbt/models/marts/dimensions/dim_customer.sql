-- dim_customer.sql
-- Kimball dimension: Customer
-- SCD Type 1 (no history – for SCD2 use snapshots)

with customers as (
    select * from {{ ref('stg_erp__customers') }}
),

final as (
    select
        -- surrogate key
        {{ dbt_utils.generate_surrogate_key(['customer_id']) }}
                                        as customer_sk,

        -- natural key
        customer_id,
        customer_code,

        -- descriptive attributes
        company_name,
        contact_name,
        contact_email,
        contact_phone,
        country,
        city,
        address,
        tax_id,
        credit_limit,
        is_active,

        -- audit
        created_at,
        updated_at,
        current_timestamp               as dw_updated_at
    from customers
)

select * from final
