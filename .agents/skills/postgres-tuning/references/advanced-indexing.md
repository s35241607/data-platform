# PostgreSQL 進階 Index 策略與 Partition 設計

## Table of Contents
1. [Index 類型完整比較](#index-類型完整比較)
2. [Index 維護與監控](#index-維護與監控)
3. [Table Partitioning](#table-partitioning)
4. [Autovacuum 調優](#autovacuum-調優)
5. [慢查詢分析 SOP](#慢查詢分析-sop)

---

## Index 類型完整比較

| Index 類型 | 適用場景 | 語法 |
|-----------|---------|------|
| **B-Tree**（預設）| 等值、範圍、排序 | `CREATE INDEX ON t(col)` |
| **Hash** | 只做等值比較（`=`）| `CREATE INDEX ON t USING hash(col)` |
| **GIN** | JSONB、陣列、全文搜尋 | `CREATE INDEX ON t USING gin(jsonb_col)` |
| **GiST** | 幾何、範圍類型 | `CREATE INDEX ON t USING gist(range_col)` |
| **BRIN** | 超大、物理有序的表（時序資料）| `CREATE INDEX ON t USING brin(created_at)` |

**BRIN 使用時機**：適用於資料按時間順序 INSERT 的大表（如日誌、事件流），Index 很小但對範圍查詢有效。

---

## Index 維護與監控

```sql
-- 查找未使用的 Index（使用率低的候選刪除對象）
SELECT
  schemaname,
  tablename,
  indexname,
  idx_scan,
  pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
WHERE idx_scan < 50
  AND indexname NOT LIKE '%pkey%'  -- 排除 PK
ORDER BY pg_relation_size(indexrelid) DESC;

-- 查找重複 Index（兩個 Index 覆蓋相同欄位）
SELECT
  indrelid::regclass AS table_name,
  array_agg(indexrelid::regclass) AS index_names
FROM pg_index
GROUP BY indrelid, indkey
HAVING COUNT(*) > 1;

-- 查找 Bloat 嚴重的 Index（需要 REINDEX）
SELECT
  indexrelname,
  pg_size_pretty(pg_relation_size(indexrelid)) AS index_size,
  idx_blks_hit::float / NULLIF(idx_blks_hit + idx_blks_read, 0) AS cache_hit_ratio
FROM pg_statio_user_indexes
ORDER BY pg_relation_size(indexrelid) DESC
LIMIT 20;

-- 重建指定 Index（不鎖表，需 PG 12+）
REINDEX INDEX CONCURRENTLY idx_orders_customer_id;
```

---

## Table Partitioning

適用場景：時序型大表（如事實表、日誌表），資料量 > 1億行。

### 範圍分區（Range Partition）

```sql
-- 按月分區的事實表
CREATE TABLE fct_events (
  event_id    UUID         NOT NULL,
  event_date  DATE         NOT NULL,
  user_id     UUID,
  event_type  VARCHAR(50),
  payload     JSONB
) PARTITION BY RANGE (event_date);

-- 建立分區（每月一個）
CREATE TABLE fct_events_2024_01
  PARTITION OF fct_events
  FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

CREATE TABLE fct_events_2024_02
  PARTITION OF fct_events
  FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
```

**dbt 搭配分區**：在 dbt incremental model 中，依月份建立分區可大幅加速 UPSERT 效率。

### 查詢分區裁剪確認

```sql
-- 設定 enable_partition_pruning = on（預設已啟用）
EXPLAIN SELECT * FROM fct_events
WHERE event_date BETWEEN '2024-01-01' AND '2024-01-31';
-- 輸出應只出現 fct_events_2024_01，而非掃描全部分區
```

---

## Autovacuum 調優

Dead Tuples 累積 → 查詢效能下降 + Table Bloat。

```sql
-- 查看各表的 Dead Tuples 狀況
SELECT
  schemaname,
  relname AS table_name,
  n_dead_tup,
  n_live_tup,
  ROUND(n_dead_tup::numeric / NULLIF(n_live_tup + n_dead_tup, 0) * 100, 2) AS dead_ratio,
  last_autovacuum,
  last_autoanalyze
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 20;
```

針對高更新頻率的表，在 `postgresql.conf` 或 `ALTER TABLE` 層級調整：

```sql
-- 針對特定表調整 autovacuum（比全局設定更精準）
ALTER TABLE erp.orders SET (
  autovacuum_vacuum_scale_factor = 0.01,  -- 預設 0.2（1% dead = 觸發 vacuum）
  autovacuum_analyze_scale_factor = 0.005
);
```

---

## 慢查詢分析 SOP

**步驟 1**：找出慢查詢

```sql
-- 啟用 pg_stat_statements（需在 postgresql.conf 加 shared_preload_libraries = 'pg_stat_statements'）
SELECT
  LEFT(query, 100) AS query_snippet,
  calls,
  ROUND(total_exec_time::numeric / 1000, 2) AS total_sec,
  ROUND(mean_exec_time::numeric, 2) AS avg_ms,
  rows
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 20;
```

**步驟 2**：EXPLAIN ANALYZE 查看執行計劃

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT ...  -- 貼上步驟 1 找到的慢查詢
```

**步驟 3**：根據執行計劃決定優化方向

```
Seq Scan on large table → 加 Index
actual rows >> rows       → ANALYZE table（更新統計）
Nested Loop with big outer → JOIN 條件缺 Index 或改查詢邏輯
Hash Join spilling to disk → 增加 work_mem
```

**步驟 4**：重置統計後確認改善效果

```sql
SELECT pg_stat_reset_single_table_counters('erp.orders'::regclass);
-- 跑完一段時間後再查 pg_stat_statements
```
