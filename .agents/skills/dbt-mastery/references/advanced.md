# dbt 進階主題參考文件

## Table of Contents
1. [增量模型（Incremental Models）](#增量模型)
2. [Snapshot（快照/SCD Type 2）](#snapshot)
3. [Macro（巨集）](#macro)
4. [Seeds（靜態參考資料）](#seeds)
5. [Packages（套件）](#packages)
6. [Source Freshness（來源新鮮度）](#source-freshness)
7. [環境與 Target 管理](#環境與-target-管理)

---

## 增量模型（Incremental Models）

適用場景：資料量龐大的事實表，每次 full refresh 成本過高。

```sql
{{
  config(
    materialized='incremental',
    unique_key='order_id',
    on_schema_change='sync_all_columns'
  )
}}

SELECT *
FROM {{ ref('stg_erp__orders') }}

{% if is_incremental() %}
  -- 只處理自上次執行後的新資料
  WHERE updated_at > (SELECT MAX(updated_at) FROM {{ this }})
{% endif %}
```

**注意事項**：
- `unique_key` 用於 MERGE（UPSERT），避免重複
- `on_schema_change='sync_all_columns'` 確保欄位變更時自動同步
- 定期執行 `dbt run --full-refresh` 重建表格避免資料漂移
- 避免在增量過濾條件中使用 `>=`（改用 `>`），防止邊界問題

---

## Snapshot（快照 / SCD Type 2）

將源資料的歷史變化追蹤為 Type 2 SCD。

```sql
-- snapshots/snap_dim_customer.sql
{% snapshot snap_dim_customer %}
  {{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='check',
      check_cols=['tier', 'country', 'email']
    )
  }}
  SELECT
    customer_id,
    customer_code,
    company_name,
    country,
    tier,
    email,
    updated_at
  FROM {{ source('erp', 'customers') }}
{% endsnapshot %}
```

執行指令：
```bash
dbt snapshot                       # 執行所有 snapshot
dbt snapshot --select snap_dim_customer
```

自動產生的欄位：
- `dbt_scd_id`：snapshot 行的唯一識別
- `dbt_valid_from` / `dbt_valid_to`：有效時間範圍（`NULL` = 當前有效）
- `dbt_updated_at`：最後更新時間

後續用法：需要當前有效資料時過濾 `dbt_valid_to IS NULL`。

---

## Macro（巨集）

在 `macros/` 目錄下建立 `.sql` 文件，封裝重複使用的邏輯。

```sql
-- macros/cents_to_dollars.sql
{% macro cents_to_dollars(column_name, precision=2) %}
  ROUND({{ column_name }} / 100.0, {{ precision }})
{% endmacro %}
```

模型中引用：
```sql
SELECT
  {{ cents_to_dollars('total_amount_cents') }} AS total_amount_usd
FROM ...
```

常用 dbt_utils macros：
```sql
-- 生成代理鍵
{{ dbt_utils.generate_surrogate_key(['order_id', 'order_item_seq']) }}

-- 產生日期序列
{{ dbt_utils.date_spine(
    datepart="day",
    start_date="cast('2020-01-01' as date)",
    end_date="cast('2030-12-31' as date)"
) }}

-- 星型 join 測試
{{ dbt_utils.expression_is_true('amount >= 0') }}
```

---

## Seeds（靜態參考資料）

放置於 `seeds/` 目錄下的 CSV 文件，適合存放：
- 查找表（mapping table）
- 國家/地區代碼
- 產品分類對照

```bash
dbt seed                    # 將所有 seed 上傳到 DB
dbt seed --select country_codes
```

模型中引用：`{{ ref('country_codes') }}`

設定（`dbt_project.yml`）：
```yaml
seeds:
  data_platform:
    +schema: seeds
    +column_types:
      country_code: varchar(3)
```

---

## Packages（套件）

`packages.yml` 推薦安裝：

```yaml
packages:
  - package: dbt-labs/dbt_utils
    version: [">=1.0.0"]
  - package: calogica/dbt_date
    version: [">=0.9.0"]
  - package: dbt-labs/dbt_expectations   # Great Expectations 測試
    version: [">=0.9.0"]
```

安裝：`dbt deps`

---

## Source Freshness（來源新鮮度）

在 `sources.yml` 中設定，定義資料的 SLA：

```yaml
sources:
  - name: erp
    freshness:
      warn_after: {count: 12, period: hour}
      error_after: {count: 24, period: hour}
    loaded_at_field: updated_at
    tables:
      - name: orders
```

執行：`dbt source freshness`

---

## 環境與 Target 管理

在 `profiles.yml` 中定義多個 target：

```yaml
data_platform:
  target: dev
  outputs:
    dev:
      type: postgres
      schema: dbt_dev_{{ env_var('DBT_USER', 'default') }}
    prod:
      type: postgres
      schema: marts
```

執行時指定環境：
```bash
dbt run --target prod
dbt test --target prod
```

**Best Practice**：在 CI/CD 中用 `--target ci` 執行測試，用 `--target prod` 部署，避免直接在 prod 上開發。
