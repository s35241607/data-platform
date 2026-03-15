---
name: dbt-mastery
description: dbt（data build tool）資深開發指南，涵蓋專案結構設計、模型分層、物化策略、資料測試、文件維護與增量模型等最佳實踐。當使用者需要開發、調試、優化 dbt 模型，或設計 dbt 專案架構時，使用此技能。
---

# dbt 開發專家技能

## 分層架構（Layer Architecture）

| 層級 | 資料夾 | 物化 | 職責 |
|------|--------|------|------|
| Staging | `models/staging/` | `view` | 1:1 對應原始 source，清洗、重新命名、型別轉換 |
| Intermediate | `models/intermediate/` | `ephemeral` / `view` | 可重用商業邏輯、複雜的跨表 JOIN |
| Marts | `models/marts/` | `table` / `incremental` | 最終分析用表（dim/fct/brg/rpt/obt） |

**核心原則**：Staging 只做格式整理，**不做** JOIN 或聚合。商業邏輯放在 Intermediate 或 Marts。

## 完整命名規範

詳細規則參見 [references/naming-conventions.md](references/naming-conventions.md)。

快速索引：

```
stg_<source>__<object>     → stg_erp__orders
int_<business_logic>       → int_order_items_enriched
dim_<entity>               → dim_customer
fct_<event>                → fct_orders
brg_<entity_a>_<entity_b>  → brg_order_promotions
rpt_<report_name>          → rpt_monthly_sales
obt_<domain>               → obt_customer_360
snap_<entity>              → snap_dim_customer （snapshots/）
```

## 必用函式

- `{{ source('source_name', 'table_name') }}` → 只在 staging 引用原始表，保持 lineage
- `{{ ref('model_name') }}` → 所有模型間的引用，**禁止**直接寫死 schema.table
- `{{ config(materialized='incremental', unique_key='id') }}` → 模型層級的物化設定

## 物化策略選擇

- **`view`**: 輕量轉換、staging 層，無需持久化數據
- **`table`**: 查詢頻繁的維度表與事實表
- **`incremental`**: 大型事實表、高頻更新場景（需定義 `unique_key`）
- **`ephemeral`**: 只作為中間 CTE 複用，不產生 DB 物件

## 測試規範（Tests）

每個模型的 `.yml` 必須定義：

```yaml
models:
  - name: fct_orders
    columns:
      - name: order_id
        tests:
          - unique
          - not_null
      - name: customer_id
        tests:
          - not_null
          - relationships:
              to: ref('dim_customer')
              field: customer_id
```

測試分層策略：
- **Staging**: `not_null`, `unique`, `accepted_values`（確保來源資料品質）
- **Marts**: `relationships`（外鍵完整性），核心指標的業務範圍測試

## 常用指令速查

```bash
dbt run                                    # 執行全部模型
dbt run --select staging                   # 只執行 staging 層
dbt run --select +fct_orders               # fct_orders 及其所有上游
dbt run --select fct_orders+               # fct_orders 及其所有下游
dbt test                                   # 執行所有測試
dbt test --select dim_customer             # 只測特定模型
dbt build                                  # run + test 合併執行
dbt docs generate && dbt docs serve        # 生成並查看資料血緣圖
dbt source freshness                       # 檢查 source 資料新鮮度
dbt compile                                # 只編譯不執行（用於 debug）
dbt snapshot                               # 執行 SCD Type 2 快照
dbt seed                                   # 載入靜態參考資料
```

## 參考文件

- **完整命名規範**：查看 [references/naming-conventions.md](references/naming-conventions.md)
- **進階主題**（增量模型、Macro、Snapshot、Seeds）：查看 [references/advanced.md](references/advanced.md)
- **測試與文件的完整策略**：查看 [references/testing-and-docs.md](references/testing-and-docs.md)
- **本專案的 profiles 與 targets 設定**：見專案根目錄的 `dbt/profiles.yml`
