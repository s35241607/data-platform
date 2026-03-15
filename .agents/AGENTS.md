# Agent 角色定義 - Data Platform

此文件定義本專案中各 AI Agent 的職責範疇，確保在協作時職責清晰。

---

## 🤖 已啟用的 Agent Skills

### 1. dbt-mastery
- **職責**：dbt 模型開發、SQL 轉換邏輯、測試腳本、文件維護
- **觸發時機**：任何 dbt 相關的開發、調試、架構設計需求
- **位置**：`.agents/skills/dbt-mastery/SKILL.md`

### 2. kimball-dw-mastery
- **職責**：資料倉儲架構設計、維度/事實表設計、SCD 處理
- **觸發時機**：設計新的 dim/fct/brg/rpt/obt 模型結構，確認粒度與關聯
- **位置**：`.agents/skills/kimball-dw-mastery/SKILL.md`

---

## 📋 協作工作流程

當接到一個建模需求時，按以下順序執行：

```
1. [kimball-dw-mastery] 確認業務流程、粒度、維度、事實
       ↓
2. [kimball-dw-mastery] 設計 Star Schema 結構（哪些是 dim/fct/brg/rpt/obt）
       ↓
3. [dbt-mastery] 決定各模型的分層（staging/intermediate/marts）
       ↓
4. [dbt-mastery] 撰寫 SQL 模型（含 {{ ref() }} 與 {{ source() }}）
       ↓
5. [dbt-mastery] 撰寫對應 .yml 測試與文件
       ↓
6. [dbt-mastery] 執行 `dbt build` 驗證
```

---

## 🔮 建議未來擴充的 Agent Skills

根據本專案的技術棧，以下是建議優先建立的額外技能：

| 技能名稱 | 觸發場景 | 優先度 |
|---------|---------|--------|
| `postgres-tuning` | 查詢效能優化、Index 設計、EXPLAIN ANALYZE | 🔴 高 |
| `data-quality-mastery` | 資料品質監控、異常偵測、SLA 定義 | 🟡 中 |
| `cdc-replication` | PostgreSQL Logical Replication、訂閱管理、lag 監控 | 🟡 中 |
| `sql-style-guide` | 統一 SQL 格式、CTE 規範、Review 準則 | 🟢 低 |

---

## ⚠️ 注意事項

### 資料安全
- **`.env` 絕對不可** commit 到 Git（已在 `.gitignore` 設定）
- 所有密碼、連線字串只放在 `.env` 中，使用 `${ENV_VAR}` 方式引用

### CDC 維護重點
- 修改 OLTP 的 Table Schema（新增/刪除欄位）前，**必須先**更新 OLAP 對應的 Table Schema
- 新增 GENERATED ALWAYS 欄位在 OLTP 時，OLAP 必須改為一般欄位（無法透過 Logical Replication 複製計算欄）
- 定期使用以下指令確認 Replication 健康狀態：
  ```sql
  -- 在 OLTP 執行
  SELECT slot_name, active, restart_lsn FROM pg_replication_slots;
  -- Lag 過大時需排查訂閱端的消費速度
  SELECT * FROM pg_stat_replication;
  ```

### dbt 開發規範
- **永遠不要** 直接在 `prod` target 上開發，使用 `dev` target
- 新增模型前，先確認命名前綴是否正確（參見 `.agents/skills/dbt-mastery/references/naming-conventions.md`）
- Staging 模型的 `schema` 應與 source 名稱對應，避免混淆

### 效能注意事項（PostgreSQL OLAP）
- 大型事實表優先使用 `incremental` 物化
- 使用 `dbt run --target prod` 前，先在 `dev` 環境完整跑過 `dbt build`
- 避免在 `dim_date` 以外的維度表使用 DATE SPINE，容易導致效能問題
