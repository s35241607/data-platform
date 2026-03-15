# dbt 完整命名規範參考文件

## Table of Contents
1. [模型前綴總覽](#模型前綴總覽)
2. [各層級詳細規則](#各層級詳細規則)
3. [欄位命名規範](#欄位命名規範)
4. [資料夾結構範例](#資料夾結構範例)
5. [注意事項與常見錯誤](#注意事項與常見錯誤)

---

## 模型前綴總覽

| 前綴 | 位置 | 物化 | 說明 |
|------|------|------|------|
| `stg_` | `models/staging/` | `view` | 原始來源清洗層，1:1 對應 source table |
| `int_` | `models/intermediate/` | `ephemeral` / `view` | 中間邏輯層，不暴露給使用者 |
| `dim_` | `models/marts/dimensions/` | `table` | 維度表（描述性屬性） |
| `fct_` | `models/marts/facts/` | `table` / `incremental` | 事實表（量化指標） |
| `brg_` | `models/marts/bridges/` | `table` | 橋接表（解決多對多關係） |
| `rpt_` | `models/marts/reports/` | `table` | 報表層（預聚合，供 BI 工具直接使用） |
| `obt_` | `models/marts/obt/` | `table` | One Big Table（高度反正規化寬表） |
| `snap_` | `snapshots/` | `snapshot` | SCD Type 2 歷史快照 |
| `seed_` | `seeds/` | — | 靜態參考資料（CSV 上傳） |

---

## 各層級詳細規則

### Staging（`stg_`）

**格式**：`stg_<source_name>__<table_name>`（雙底線分隔來源與資料表）

```
stg_erp__orders.sql
stg_erp__customers.sql
stg_erp__products.sql
stg_stripe__payments.sql
stg_shopify__order_items.sql
```

**規則**：
- **只做**：重新命名欄位、型別轉換、基礎過濾（排除測試資料）、計算衍生欄（如 `full_name`）
- **禁止**：JOIN 其他 stg 模型、任何聚合、業務邏輯
- 每一個 source table 只能對應**一個** stg 模型

---

### Intermediate（`int_`）

**格式**：`int_<business_concept>_<action>.sql`

```
int_orders_enriched.sql
int_order_items_aggregated.sql
int_customer_lifetime_metrics.sql
```

**規則**：
- 通常為 `ephemeral`（不產生 DB 物件）
- 可以 JOIN 多個 stg 模型或其他 int 模型
- **不應**被 BI 工具或最終使用者直接查詢

---

### Dimensions（`dim_`）

**格式**：`dim_<entity_plural>.sql`

```
dim_customers.sql
dim_products.sql
dim_date.sql
dim_order_flags.sql     ← Junk Dimension
```

**規則**：
- 使用代理鍵（SK），欄位命名為 `<entity>_key`（如 `customer_key`）或 `<entity>_id`
- 表名使用**複數**（`customers` 而非 `customer`）
- 扁平化，不做 Snowflaking

---

### Facts（`fct_`）

**格式**：`fct_<business_process_plural>.sql`

```
fct_orders.sql
fct_order_items.sql
fct_monthly_inventory_snapshots.sql
fct_order_pipeline.sql              ← Accumulating Snapshot
```

**規則**：
- 只放量化指標與 FK，**不放**維度的描述性欄位
- PK 使用 Surrogate Key

---

### Bridge Tables（`brg_`）

**格式**：`brg_<entity_a>_<entity_b>.sql`

```
brg_orders_promotions.sql
brg_customers_segments.sql
brg_products_categories.sql
```

**規則**：
- 複合 PK = 兩端的 FK 組合（需加 `unique` compound test）
- 可額外包含關聯的屬性（如折扣金額、有效期）
- 通常物化為 `table`

---

### Report Models（`rpt_`）

**格式**：`rpt_<subject>_<granularity>.sql` 或 `rpt_<report_name>.sql`

```
rpt_monthly_sales_by_product.sql
rpt_customer_cohort_analysis.sql
rpt_daily_revenue_summary.sql
```

**規則**：
- 為特定 BI 報表或儀表板預計算
- 通常物化為 `table`，**不應**再被其他模型引用（終端層）
- 可包含聚合、CASE WHEN、排名等複雜邏輯

---

### One Big Table（`obt_`）

**格式**：`obt_<domain>.sql`

```
obt_customer_360.sql
obt_order_analysis.sql
```

**規則**：
- 將核心維度的屬性與事實指標合併進一張寬表
- 適合現代雲端 DW（BigQuery、Redshift、ClickHouse），利用列儲存效能
- 非 Kimball 正統，但常用於自助分析場景
- **只作為終端消費層**，不被其他模型引用

---

### Snapshots（`snap_`）

**格式**：`snap_<source_entity>.sql`（放在 `snapshots/` 目錄）

```
snapshots/snap_customers.sql
snapshots/snap_products.sql
```

**規則**：
- 使用 dbt `snapshot` 語法，自動生成 `dbt_valid_from`, `dbt_valid_to`, `dbt_scd_id`
- 通常作為 `dim_` SCD Type 2 的數據來源

---

## 欄位命名規範

| 類型 | 規則 | 範例 |
|------|------|------|
| **Primary Key** | `<entity>_id` 或 `<entity>_key` | `customer_id`, `order_key` |
| **Foreign Key** | `<referenced_entity>_id` | `customer_id`, `product_id` |
| **Date** | `<event>_date` | `order_date`, `ship_date` |
| **Timestamp** | `<event>_at`（UTC）| `created_at`, `updated_at` |
| **Boolean** | `is_<state>` 或 `has_<attribute>` | `is_active`, `has_discount` |
| **Amount/Money** | `<metric>_amount` | `total_amount`, `discount_amount` |
| **Count** | `<metric>_count` | `order_count`, `item_count` |
| **Rate/Ratio** | `<metric>_rate` | `discount_rate`, `conversion_rate` |
| **Duration** | `<metric>_days` / `<metric>_seconds` | `shipping_days`, `session_seconds` |

---

## 資料夾結構範例

```
models/
├── staging/
│   └── erp/
│       ├── _erp__sources.yml       ← source 宣告
│       ├── stg_erp__customers.sql
│       ├── stg_erp__orders.sql
│       └── stg_erp__order_items.sql
├── intermediate/
│   ├── int_orders_enriched.sql
│   └── int_customer_metrics.sql
└── marts/
    ├── dimensions/
    │   ├── dim_customers.sql
    │   ├── dim_products.sql
    │   └── dim_date.sql
    ├── facts/
    │   ├── fct_orders.sql
    │   └── fct_order_items.sql
    ├── bridges/
    │   └── brg_orders_promotions.sql
    ├── reports/
    │   └── rpt_monthly_sales.sql
    └── obt/
        └── obt_customer_360.sql

snapshots/
└── snap_customers.sql
```

---

## 注意事項與常見錯誤

| ❌ 錯誤 | ✅ 正確 |
|---------|---------|
| `orders.sql`（無前綴） | `fct_orders.sql` |
| `stg_orders.sql`（stg 缺少 source） | `stg_erp__orders.sql` |
| `rpt_sales` 被 `fct_orders` 引用 | rpt 只作為終端層，不被其他模型引用 |
| `dim_customer`（單數） | `dim_customers`（複數） |
| `customer_name` 放在 `fct_orders` | `customer_name` 放在 `dim_customers`，fct 只放 FK |
| Snapshot 放在 `models/` 目錄 | Snapshot 放在 `snapshots/` 目錄 |
