# Kimball 進階建模技巧與反模式

## Table of Contents
1. [進階維度技巧](#進階維度技巧)
2. [事實表進階模式](#事實表進階模式)
3. [Conformed Dimensions（一致性維度）](#conformed-dimensions)
4. [常見反模式（Anti-Patterns）](#常見反模式)
5. [資料集市（Data Mart）設計步驟](#資料集市設計步驟)
6. [本專案的 Star Schema 參考](#本專案的-star-schema-參考)

---

## 進階維度技巧

### Role-Playing Dimension（角色扮演維度）
同一個 `dim_date` 以不同 alias 在事實表中多次出現：

```sql
-- fct_orders.sql
SELECT
  o.order_id,
  order_date.date_id     AS order_date_id,
  ship_date.date_id      AS ship_date_id,
  delivery_date.date_id  AS delivery_date_id,
  o.total_amount
FROM stg_erp__orders o
LEFT JOIN {{ ref('dim_date') }} AS order_date    ON o.order_date = order_date.full_date
LEFT JOIN {{ ref('dim_date') }} AS ship_date     ON o.ship_date = ship_date.full_date
LEFT JOIN {{ ref('dim_date') }} AS delivery_date ON o.delivery_date = delivery_date.full_date
```

### Junk Dimension（垃圾維度）
將多個低基數的 flag/status 欄位（如 is_priority, payment_method, channel）合併為一張維度表，
避免事實表過寬。適用於基數 < 100 的 flag 欄位組合：

```sql
-- dim_order_flags.sql
SELECT DISTINCT
  {{ dbt_utils.generate_surrogate_key(['is_priority', 'payment_method', 'sales_channel']) }} AS order_flag_id,
  is_priority,
  payment_method,
  sales_channel
FROM {{ ref('stg_erp__orders') }}
```

### Multi-Valued Dimension / Bridge Table（橋接表）
解決多對多關係，例如一筆訂單對應多個促銷活動：

```
fct_orders ─── bridge_order_promotions ─── dim_promotion
               (order_id, promotion_id)
```

```sql
-- bridge_order_promotions.sql
SELECT
  {{ dbt_utils.generate_surrogate_key(['order_id', 'promotion_id']) }} AS bridge_id,
  order_id,
  promotion_id,
  discount_amount
FROM {{ ref('stg_erp__order_promotions') }}
```

---

## 事實表進階模式

### Accumulating Snapshot（累積快照）
追蹤訂單生命週期的各個里程碑：

```sql
-- fct_order_pipeline.sql
SELECT
  order_id,
  order_placed_date_id,
  confirmed_date_id,         -- 可為 NULL（未發生時）
  shipped_date_id,           -- 可為 NULL
  delivered_date_id,         -- 可為 NULL
  -- 計算各階段耗時
  DATEDIFF('day', order_placed_date, confirmed_date) AS days_to_confirm,
  DATEDIFF('day', confirmed_date, shipped_date)      AS days_to_ship,
  current_status
FROM ...
```

### Periodic Snapshot（週期快照）
適合追蹤餘額、庫存等隨時間變化的量：

```sql
-- fct_monthly_inventory_snapshot.sql
SELECT
  DATE_TRUNC('month', snapshot_date) AS snapshot_month,
  product_id,
  warehouse_id,
  quantity_on_hand,
  quantity_reserved,
  reorder_point
FROM {{ ref('stg_inventory') }}
WHERE snapshot_date = LAST_DAY(snapshot_date)  -- 月末快照
```

### Factless Fact Table（無事實的事實表）
用於記錄「事件發生」本身（無數字），或 Coverage（覆蓋關係）：

```sql
-- fct_student_attendance.sql
-- 每出勤一次記一行，數量就是出現次數
SELECT
  student_id,
  course_id,
  date_id,
  1 AS attended   -- 無實際 Fact，用 1 表示出席事件
FROM {{ ref('stg_attendance') }}
```

---

## Conformed Dimensions（一致性維度）

一致性維度是跨多個事實表、資料集市共用的同一份維度表，確保不同分析的「口徑」一致。

**識別原則**：如果 `dim_customer` 同時在銷售事實表和服務事實表中出現，它就必須是 Conformed Dimension。

**在 dbt 中的實作**：
- 建立共用的 `dim_date.sql`, `dim_customer.sql`, `dim_product.sql`
- 所有 marts 的事實表透過 `{{ ref('dim_customer') }}` 引用
- 避免在不同 mart 中分別建立同名但邏輯不同的維度表

**常見共用維度**：
- `dim_date`：所有時間相關的事實都需要
- `dim_customer`：銷售、服務、行銷事實共用
- `dim_product`：銷售、庫存、採購事實共用

---

## 常見反模式（Anti-Patterns）

| 反模式 | 問題 | 正確做法 |
|--------|------|----------|
| **過早聚合** | 事實表儲存月度/週度彙總 | 始終儲存最細粒度，讓 BI 工具做聚合 |
| **Snowflaking 維度** | 維度表再正規化（含 FK 到其他維度表）| Denormalize，展開成扁平寬表 |
| **描述屬性放在事實表** | `fct_orders` 中直接放 `customer_name` | FK 指向 `dim_customer`，保持分離 |
| **無 Surrogate Key** | 用自然業務鍵（如客戶代碼）當 PK | 統一使用系統生成的 SK |
| **NULL 的維度屬性** | `country = NULL` 在報表中消失 | 替換為 `'Unknown'` 或 `'N/A'` |
| **混合粒度事實表** | 同一表中有明細行和彙總行 | 分開建立不同粒度的事實表 |

---

## 資料集市設計步驟

1. **與業務端確認分析需求**：「你想回答什麼問題？」→ 確定業務流程
2. **繪製初版 Star Schema 圖**：中間放 Fact，周圍放 Dimensions
3. **逐欄定義 Grain**：每一行代表什麼？
4. **識別所有 FK 和指標**：指針接維度，指標放事實
5. **建立 dbt 模型骨架**：先寫 staging，再寫 dims，最後寫 facts
6. **加入測試**：PK + FK + 業務合理性驗證
7. **迭代**：與業務端確認報表是否正確

---

## 本專案的 Star Schema 參考

```
                     dim_date
                        │
dim_customer ──── fct_orders ──── dim_product
                        │
                fct_order_items ── dim_product
                        │
                    dim_date
```

| 模型 | 粒度 | 類型 |
|------|------|------|
| `fct_orders` | 每筆訂單（一行=一張訂單） | Transaction Fact |
| `fct_order_items` | 每筆訂單明細行（一行=一項商品） | Transaction Fact |
| `dim_customer` | 每位客戶 | SCD Type 1（含 Snapshot 版本） |
| `dim_product` | 每個產品 | SCD Type 1 |
| `dim_date` | 每一個日曆日（2020-2030） | Static Dimension |
