---
name: kimball-dw-mastery
description: Kimball 維度建模方法論（Star Schema 星狀模型）的資深設計指南。當使用者需要設計資料倉儲結構、定義事實表與維度表的 grain、處理 SCD（慢變維度）、或建立可供分析的資料集市時，使用此技能。
---

# Kimball 維度建模專家技能

## 四步建模流程（必須依序執行）

1. **識別業務流程**：確認要分析的業務行為（例如：銷售、訂單履行、庫存）
2. **宣告粒度（Grain）**：定義事實表中「一行代表什麼」（例如：每一筆訂單明細行）
3. **識別維度（Dimensions）**：回答 Who / What / When / Where / Why？
4. **識別事實（Facts）**：找出可量化的指標（例如：金額、數量、次數）

> ⚠️ **粒度是最重要的決策**：設計為最細粒度，聚合容易，拆分幾乎不可能。

## 事實表（Fact Table）設計要點

| 項目 | 規範 |
|------|------|
| 主鍵 | Surrogate Key（`{{ dbt_utils.generate_surrogate_key([...]) }}`）|
| FK | 每個維度對應一個 FK 欄位 |
| 指標 | 數值型量化指標（`amount`, `quantity`, `duration`）|
| 退化維度 | 訂單編號等單一屬性可直接放在事實表中 |
| 不允許 | 維度的描述性屬性（如 customer_name）放入事實表 |

### 三種事實表類型

- **Transaction Fact**：最常用，每筆業務事件一行（訂單、點擊）
- **Periodic Snapshot**：定期快照（月底庫存量、每日餘額）
- **Accumulating Snapshot**：追蹤流程進度（訂單 → 出貨 → 收款），含多個日期 FK

## 維度表（Dimension Table）設計要點

- **代理鍵（Surrogate Key）**：使用系統生成的 SK 取代自然業務鍵，避免來源異動影響 DWH
- **扁平化（Denormalize）**：不做 Snowflake（正規化），將相關屬性全部展開到一張寬表
- **NULL 處理**：維度的 NULL 屬性替換為 `'Unknown'` 或 `'N/A'`，避免報表過濾出現問題
- **Conformed Dimensions（一致性維度）**：`dim_date`、`dim_customer` 需跨多個事實表共用，確保報表口徑一致

## 慢變維度（SCD，Slowly Changing Dimensions）

| 類型 | 策略 | dbt 實作 |
|------|------|----------|
| **Type 1** | 直接覆蓋舊值（無歷史） | 一般 `table` 物化 |
| **Type 2** | 新增一行保留歷史（最常用） | dbt `snapshot`，加 `valid_from`, `valid_to`, `is_current` |
| **Type 3** | 保留新舊兩個欄位（partial history） | 較少使用，加 `_previous` 欄位 |

**Type 2 dbt Snapshot 範例**：
```sql
{% snapshot snap_customer %}
  {{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='check',
      check_cols=['tier', 'country']
    )
  }}
  SELECT * FROM {{ source('erp', 'customers') }}
{% endsnapshot %}
```

## 常見特殊技巧

- **Junk Dimension（垃圾維度）**：將多個低基數的 flag/status 欄位合併為一張維度表，避免事實表過寬
- **Role-Playing Dimension（角色扮演維度）**：同一個 `dim_date` 以不同名稱 alias 多次使用（`order_date`, `ship_date`, `delivery_date`）
- **Bridge Table（橋接表）**：解決多對多關係（如：一個訂單對應多個促銷活動）

## 設計品質檢核清單

- [ ] 每一個指標都在最細粒度的事實表中？
- [ ] 所有維度表都使用 Surrogate Key？
- [ ] 是否有 Snowflaking（需要 Denormalize 展開）？
- [ ] `dim_date` 是否涵蓋所有時間維度？
- [ ] 維度的 NULL 是否全部替換為 'Unknown'？
- [ ] 跨事實表的共用維度是否已 Conformed？

## 參考文件

- **建模進階技巧與反模式**：查看 [references/advanced-modeling.md](references/advanced-modeling.md)
- **本專案的 Star Schema 設計圖**：詳見 `dbt/models/` 目錄的 `sources.yml`
