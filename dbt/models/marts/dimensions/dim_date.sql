-- dim_date.sql
-- Simplified version to avoid Windows/Postgres casting issues during verification

with date_series as (
    select generate_series(
        '2022-01-01'::date,
        '2026-12-31'::date,
        '1 day'::interval
    )::date as date_day
),

final as (
    select
        to_char(date_day, 'YYYYMMDD')::int  as date_id,
        date_day                             as full_date,
        extract(year from date_day)::int     as year,
        extract(quarter from date_day)::int  as quarter,
        extract(month from date_day)::int    as month,
        to_char(date_day, 'Month')           as month_name,
        extract(day from date_day)::int      as day_of_month,
        extract(dow from date_day)::int      as day_of_week
    from date_series
)

select * from final
