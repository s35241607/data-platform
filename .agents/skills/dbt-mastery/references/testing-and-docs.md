# dbt 測試與文件策略參考文件

## Table of Contents
1. [測試分層策略](#測試分層策略)
2. [內建測試詳解](#內建測試詳解)
3. [dbt_expectations 進階測試](#dbt_expectations-進階測試)
4. [Unit Testing（單元測試）](#unit-testing)
5. [文件最佳實踐](#文件最佳實踐)
6. [品質 Checklist](#品質-checklist)

---

## 測試分層策略

| 層級 | 測試重點 | 常用測試 |
|------|----------|----------|
| **Source** | 資料新鮮度、基礎完整性 | `not_null`, `unique`, `source freshness` |
| **Staging** | 格式清洗後的品質 | `not_null`, `unique`, `accepted_values` |
| **Intermediate** | JOIN 後的唯一性和完整性 | `unique`, `not_null` on composite keys |
| **Marts** | 外鍵關係、業務指標合理性 | `relationships`, `expression_is_true` |

---

## 內建測試詳解

```yaml
models:
  - name: fct_orders
    columns:
      - name: order_id
        tests:
          - unique           # PK 必備
          - not_null         # PK 必備
      - name: customer_id
        tests:
          - not_null
          - relationships:
              to: ref('dim_customer')
              field: customer_id
      - name: status
        tests:
          - accepted_values:
              values: ['pending', 'confirmed', 'shipped', 'delivered', 'cancelled']
      - name: total_amount
        tests:
          - not_null
```

---

## dbt_expectations 進階測試

需安裝 `dbt-labs/dbt_expectations` package：

```yaml
- name: total_amount
  tests:
    - dbt_expectations.expect_column_values_to_be_between:
        min_value: 0
        max_value: 1000000
        row_condition: "status != 'cancelled'"

- name: email
  tests:
    - dbt_expectations.expect_column_values_to_match_regex:
        regex: "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$"

- name: order_date
  tests:
    - dbt_expectations.expect_column_values_to_be_of_type:
        column_type: date
```

模型層級測試：
```yaml
- name: fct_orders
  tests:
    - dbt_expectations.expect_table_row_count_to_be_between:
        min_value: 1000
        max_value: 10000000
    - dbt_expectations.expect_compound_columns_to_be_unique:
        column_list: ["customer_id", "order_date"]
```

---

## Unit Testing（單元測試）

dbt 1.8+ 支援 Unit Test，用已知輸入驗證 SQL 邏輯的正確性：

```yaml
# tests/unit/test_fct_orders_total_calc.yml
unit_tests:
  - name: test_fct_orders_total_calculation
    model: fct_orders
    given:
      - input: ref('stg_erp__orders')
        rows:
          - {order_id: 1, quantity: 2, unit_price: 100, discount_rate: 0.1}
          - {order_id: 2, quantity: 5, unit_price: 50, discount_rate: 0.0}
    expect:
      rows:
        - {order_id: 1, total_amount: 180.0}  # 2 * 100 * (1 - 0.1)
        - {order_id: 2, total_amount: 250.0}  # 5 * 50 * (1 - 0.0)
```

執行：`dbt test --select test_type:unit`

---

## 文件最佳實踐

### Schema YAML 結構

```yaml
version: 2

models:
  - name: fct_orders
    description: >
      訂單事實表。粒度為每筆訂單（一行 = 一張訂單）。
      適用於銷售業績報表、客戶購買行為分析。
      主要使用者：Business Intelligence 團隊。
    columns:
      - name: order_id
        description: 訂單唯一識別碼（代理鍵）
      - name: customer_id
        description: 關聯至 dim_customer 的外鍵
      - name: total_amount
        description: 訂單總金額（已扣除折扣，單位：TWD）
      - name: order_date_id
        description: 關聯至 dim_date 的外鍵，格式為 YYYYMMDD 整數
```

### 使用 doc blocks（長描述）

```sql
-- models/marts/facts/fct_orders.md
{% docs fct_orders %}
# 訂單事實表

這是核心業務事實表，記錄每一筆訂單的關鍵指標。

## 資料來源
- OLTP erp.orders（透過 CDC 同步）

## 更新頻率
每1小時更新一次（增量模型）

## 注意事項
- 已取消訂單（status='cancelled'）仍保留在表中
- `total_amount` 為含稅金額
{% enddocs %}
```

---

## 品質 Checklist

在提交 PR 前確認：

- [ ] 所有新模型有對應的 `.yml` 描述
- [ ] PK 欄位有 `unique` + `not_null` 測試
- [ ] FK 欄位有 `relationships` 測試
- [ ] 複雜商業邏輯有 Unit Test 覆蓋
- [ ] 只使用 `{{ ref() }}` 和 `{{ source() }}`，無硬編碼 schema
- [ ] Incremental model 有定義 `unique_key`
- [ ] `dbt build` 通過（run + test 全部成功）
