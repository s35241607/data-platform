---
name: sql-style-guide
description: 統一 SQL 撰寫風格指南，涵蓋 CTE 結構規範、關鍵字大小寫、縮排、JOIN 寫法、欄位命名、以及 dbt 模型的 SQL 格式最佳實踐。當使用者需要 Code Review SQL、統一團隊 SQL 風格、或確保 dbt 模型符合撰寫規範時，使用此技能。
---

# SQL 風格指南技能

## 核心規則

| 規則 | 規範 |
|------|------|
| 關鍵字 | **大寫**（`SELECT`, `FROM`, `WHERE`, `JOIN`）|
| 欄位/表名 | **小寫 snake_case**（`customer_id`, `order_date`）|
| 縮排 | **4 個空格**，不使用 Tab |
| 行寬 | 建議 **≤ 120 字元** |
| 逗號 | **行末**（trailing comma），方便 diff |
| 別名 | 使用 `AS` 明確標示，不省略 |

## CTE 結構（dbt 模型標準格式）

```sql
-- 使用 CTE 取代子查詢，每個 CTE 只做一件事
WITH

-- 1. 引用上游模型（放在最上方，一目了然）
orders AS (
    SELECT * FROM {{ ref('stg_erp__orders') }}
),

customers AS (
    SELECT * FROM {{ ref('dim_customers') }}
),

-- 2. 轉換邏輯
orders_with_customer AS (
    SELECT
        o.order_id,
        o.order_date,
        o.total_amount,
        c.company_name,
        c.country,
    FROM orders AS o
    LEFT JOIN customers AS c
        ON o.customer_id = c.customer_id
),

-- 3. 最終聚合或輸出
final AS (
    SELECT
        order_id,
        order_date,
        total_amount,
        company_name,
        country,
    FROM orders_with_customer
    WHERE total_amount > 0
)

SELECT * FROM final
```

## JOIN 規範

```sql
-- ✅ 正確：明確指定 JOIN 類型、對齊 ON 條件
SELECT
    o.order_id,
    c.company_name,
FROM fct_orders AS o
LEFT JOIN dim_customers AS c
    ON o.customer_id = c.customer_id
LEFT JOIN dim_date AS d
    ON o.order_date = d.full_date

-- ❌ 錯誤：使用隱式 JOIN（逗號分隔）
SELECT o.order_id, c.company_name
FROM fct_orders o, dim_customers c
WHERE o.customer_id = c.customer_id
```

## SELECT 規範

```sql
-- ✅ 正確：每欄一行，明確加上 table alias
SELECT
    o.order_id,
    o.order_date,
    o.total_amount,
    c.company_name AS customer_name,
    d.year_month,
FROM ...

-- ❌ 錯誤：SELECT * 在 marts 層（stg 層可以接受）
SELECT * FROM fct_orders
```

## 條件式（CASE WHEN）

```sql
-- ✅ 正確：每個 WHEN 獨立一行，END 後加別名
CASE
    WHEN status = 'delivered' THEN 'Completed'
    WHEN status IN ('shipped', 'confirmed') THEN 'In Progress'
    WHEN status = 'cancelled' THEN 'Cancelled'
    ELSE 'Unknown'
END AS order_status_label,

-- ❌ 錯誤：全部擠在一行
CASE WHEN status = 'delivered' THEN 'Completed' WHEN status = 'cancelled' THEN 'Cancelled' ELSE 'Other' END
```

## 布林 & 比較

```sql
-- ✅ 正確
WHERE is_active = TRUE
WHERE order_date >= '2024-01-01'
WHERE customer_id IS NOT NULL

-- ❌ 錯誤
WHERE is_active          -- 布林欄位不要省略 = TRUE
WHERE order_date >= current_date - 365  -- 容易誤解，用 INTERVAL 更清楚
WHERE NOT customer_id IS NULL          -- 用 IS NOT NULL
```

## 注釋規範

```sql
-- 單行注釋：使用 -- 加一個空格，說明「為什麼」而非「是什麼」

/*
  多行注釋，用於說明複雜商業邏輯
  例如：此 CTE 過濾掉因系統錯誤產生的重複訂單（ticket #1234）
*/
```

## dbt 模型開頭格式

每個 dbt 模型的第一行必須是 `config` block（若需要），然後是注釋說明：

```sql
{{
    config(
        materialized='incremental',
        unique_key='order_id',
        on_schema_change='sync_all_columns'
    )
}}

-- fct_orders.sql
-- 粒度：每筆訂單（一行 = 一張訂單）
-- 來源：stg_erp__orders, dim_customers, dim_date
-- 更新：增量模型，以 updated_at > last_run 為過濾條件

WITH
...
```

## Code Review 檢查清單

- [ ] 所有關鍵字是否大寫？
- [ ] 是否有未加 `AS` 的別名？
- [ ] `JOIN` 是否都有明確的類型（LEFT/INNER/...）？
- [ ] 是否有 `SELECT *` 在 marts 層？
- [ ] CTE 是否每個只做一件事？
- [ ] 複雜邏輯是否有注釋說明「為什麼」？
- [ ] 是否有 magic number（直接寫死數字，如 `status = 3`）？
