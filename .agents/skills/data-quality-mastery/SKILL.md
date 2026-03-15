---
name: data-quality-mastery
description: 資料品質監控與異常偵測指南，涵蓋 dbt 測試策略、Source Freshness 設定、資料品質 KPI 定義、異常規則設計與 SLA 告警機制。當使用者需要設計資料品質框架、定義測試覆蓋率、或處理資料異常偵測時，使用此技能。
---

# 資料品質專家技能

## 資料品質的五個維度

| 維度 | 定義 | dbt 測試對應 |
|------|------|-------------|
| **完整性（Completeness）** | 重要欄位不得為 NULL | `not_null` |
| **唯一性（Uniqueness）** | PK 不重複 | `unique` |
| **有效性（Validity）** | 值在允許範圍內 | `accepted_values`, `expression_is_true` |
| **一致性（Consistency）** | 跨表 FK 關聯正確 | `relationships` |
| **新鮮度（Freshness）** | 資料在 SLA 時間內更新 | `source freshness` |

## Source Freshness 設定（SLA 定義）

```yaml
# models/staging/erp/_erp__sources.yml
sources:
  - name: erp
    database: dwh
    schema: erp
    freshness:
      warn_after:  {count: 6,  period: hour}   # 超過 6 小時警告
      error_after: {count: 24, period: hour}   # 超過 24 小時錯誤
    loaded_at_field: updated_at                # 判斷新鮮度的時間戳欄位
    tables:
      - name: orders
      - name: customers
        freshness:                             # 可覆寫個別表的 SLA
          warn_after: {count: 1, period: day}
```

執行：`dbt source freshness`

## 測試分層策略

```
Source 層：快速失敗（資料根本壞掉就不繼續了）
  → not_null on PK, source freshness

Staging 層：格式品質（確認清洗後的資料合理）
  → unique, accepted_values, 數值範圍

Marts 層：業務邏輯品質（保護報表正確性）
  → relationships（外鍵）, 業務規則, 異常偵測
```

## 資料品質 KPI 設計

針對核心業務資料，定義可量化的品質指標：

```sql
-- 範例：訂單資料品質 KPI 模型
-- models/marts/reports/rpt_data_quality_orders.sql
WITH quality_checks AS (
  SELECT
    CURRENT_DATE AS check_date,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer_count,
    SUM(CASE WHEN total_amount < 0 THEN 1 ELSE 0 END) AS negative_amount_count,
    SUM(CASE WHEN order_date > CURRENT_DATE THEN 1 ELSE 0 END) AS future_date_count,
    COUNT(DISTINCT order_id) AS unique_order_count
  FROM {{ ref('fct_orders') }}
  WHERE order_date >= CURRENT_DATE - INTERVAL '7 days'
)
SELECT
  *,
  -- 計算品質分數（越高越好）
  ROUND(
    100.0 * (1 - (null_customer_count + negative_amount_count + future_date_count)::float / NULLIF(total_orders, 0)),
    2
  ) AS quality_score
FROM quality_checks
```

## 進階測試：dbt_expectations

安裝 `dbt-labs/dbt_expectations`，提供豐富的異常偵測能力：

```yaml
- name: total_amount
  tests:
    - dbt_expectations.expect_column_values_to_be_between:
        min_value: 0
        max_value: 10000000

- name: fct_orders  # 模型層級測試
  tests:
    - dbt_expectations.expect_table_row_count_to_be_between:
        min_value: 100      # 每日至少 100 筆訂單
    - dbt_expectations.expect_column_pair_values_A_to_be_greater_than_B:
        column_A: ship_date
        column_B: order_date
        or_equal: true
```

## 異常告警原則

- **Staging 測試失敗** → 阻擋 Pipeline（`dbt build` 失敗，不繼續跑下游）
- **Marts 測試失敗** → 警告 + 通知，但 Pipeline 可繼續（避免單一異常癱瘓整個 DWH）
- **Source Freshness 錯誤** → 最高優先級告警（資料根本沒進來）

在 CI/CD（GitLab CI）中整合：
```yaml
# .gitlab-ci.yml
dbt_test:
  script:
    - dbt source freshness --target prod
    - dbt build --target prod --fail-fast
  allow_failure: false
```

## 參考文件

- **完整測試配置範例與 Unit Test**：查看 dbt-mastery 的 [references/testing-and-docs.md](../dbt-mastery/references/testing-and-docs.md)
