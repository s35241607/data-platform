-- dim_date.sql
-- 粒度：每個日曆日（2020-01-01 ~ 2030-12-31）
{{
    config(materialized='table')
}}

WITH date_spine AS (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2020-01-01' as date)",
        end_date="cast('2031-01-01' as date)"
    )}}
)

SELECT
    TO_CHAR(date_day, 'YYYYMMDD')::INT         AS date_id,
    date_day                                    AS full_date,
    EXTRACT(YEAR  FROM date_day)::INT           AS year,
    EXTRACT(QUARTER FROM date_day)::INT         AS quarter,
    EXTRACT(MONTH FROM date_day)::INT           AS month,
    TO_CHAR(date_day, 'Month')                  AS month_name,
    TO_CHAR(date_day, 'Mon')                    AS month_short,
    EXTRACT(WEEK FROM date_day)::INT            AS week_of_year,
    EXTRACT(DOW FROM date_day)::INT             AS day_of_week,   -- 0=Sun, 6=Sat
    TO_CHAR(date_day, 'Day')                    AS day_name,
    EXTRACT(DOY FROM date_day)::INT             AS day_of_year,
    TO_CHAR(date_day, 'YYYY-MM')               AS year_month,
    CONCAT('Q', EXTRACT(QUARTER FROM date_day)) AS quarter_label,
    CASE WHEN EXTRACT(DOW FROM date_day) IN (0, 6) THEN TRUE ELSE FALSE END AS is_weekend,
    CASE WHEN EXTRACT(DOW FROM date_day) IN (0, 6) THEN FALSE ELSE TRUE END AS is_weekday
FROM date_spine
