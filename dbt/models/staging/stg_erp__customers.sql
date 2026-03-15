-- stg_erp__customers.sql
-- Staging model for ERP customers
-- Cleans and standardizes customer data from the raw CDC layer

with source as (
    select * from {{ source('erp', 'customers') }}
),

renamed as (
    select
        -- ids
        customer_id::uuid                   as customer_id,
        customer_code,

        -- attributes
        company_name,
        contact_name,
        contact_email,
        contact_phone,
        country,
        city,
        address,
        tax_id,

        -- metrics
        credit_limit::numeric(15, 2)        as credit_limit,

        -- booleans
        is_active::boolean                  as is_active,

        -- timestamps
        created_at::timestamptz             as created_at,
        updated_at::timestamptz             as updated_at
    from source
)

select * from renamed
