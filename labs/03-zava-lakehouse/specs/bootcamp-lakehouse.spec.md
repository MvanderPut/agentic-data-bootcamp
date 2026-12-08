# Zava lakehouse: data contract

This file says **what** the lakehouse must contain. The lab rules in
`.github/copilot-instructions.md` say **how** Copilot works with the
participant. The fixed check at the end of each notebook tests this contract.
Never change that check, the CSVs or the expected values to make a run pass:
fix the generated code instead.

## 1. Story

Chloe (`C003`) orders a planter on 11 October 2026 (order `O1003`) as a
Utrecht, Plus customer. On 2 November she moves to Amsterdam and becomes
Premium. The lakehouse answers both questions:

- Who is Chloe now? **Amsterdam, Premium.**
- Who was she when she bought? **Utrecht, Plus.**

Bronze keeps the files as they arrived. Silver keeps every dated customer
version (slowly changing dimension type 2, SCD2). Gold links each sale to the
customer version that was valid on the order date. Those three layers complete
the core lab. Two optional materialized lake views (MLVs) serve summaries
from Silver after the core lab. Standard, Plus and Premium are loyalty levels,
not lakehouse layers.

## 2. Names

| Item | Name |
|---|---|
| Lakehouse (schemas on) | `lh_bootcamp` |
| Core notebooks | `nb_bootcamp_bronze`, `nb_bootcamp_silver`, `nb_bootcamp_gold` |
| Optional notebook | `nb_bootcamp_mlv`, run separately after Challenge 04 |
| Pipeline | `pl_bootcamp_build`: Bronze → Silver → Gold, in series |
| Schemas | `bronze`, `silver`, `gold`, `lab_ops` |

## 3. Inputs

| OneLake path | Arrives in | Rows |
|---|---|---|
| `Files/bootcamp/initial/customers.csv` | Challenge 01 | 6 |
| `Files/bootcamp/initial/products.csv` | Challenge 01 | 4 |
| `Files/bootcamp/initial/stores.csv` | Challenge 01 | 2 |
| `Files/bootcamp/initial/orders.csv` | Challenge 01 | 7 |
| `Files/bootcamp/initial/order_lines.csv` | Challenge 01 | 9 |
| `Files/bootcamp/changes/customer_changes.csv` | Challenge 04 | 3 |

The files never change after upload. Headers and values match `data/bootcamp/`.
Orders are dated 10–16 October 2026. The `changes/` folder exists but stays
empty until Challenge 04.

The change batch is effective `2026-11-02T00:00:00`:

| Operation | Customer | Outcome |
|---|---|---|
| `U` | C003 Chloe | Utrecht, Plus closes; Amsterdam, Premium opens |
| `I` | C007 Guus | One new current version |
| `D` | C002 Bram | Leaves the current list; his history stays |

## 4. Rules for every layer

- **Separate layers.** Each notebook writes only its own schema, plus its own
  rows in `lab_ops.cdf_watermarks`. Silver reads only Bronze, Gold reads only
  Silver, and the optional MLVs read only Silver.
- **Change data feed (CDF).** Turn it on when each Bronze and Silver table is
  created (`delta.enableChangeDataFeed = true`). Gold tables don't need it.
- **Clean data.** Bronze only trims strings, turns empty strings into null
  and drops rows that are entirely null. No quarantine or repair rules.
- **Locked schemas.** Use exactly the columns and types below. No
  `mergeSchema` or schema evolution.
- **Reruns change nothing.** Without new input, a rerun of Bronze, Silver or
  Gold leaves rows and Delta versions unchanged. Use these write patterns:

| Table | Write pattern | Key |
|---|---|---|
| Raw Bronze tables | `CREATE TABLE IF NOT EXISTS ... AS SELECT`, never rewritten | the CSV rows |
| `bronze.customer_changes_source` | `INSERT ... WHERE NOT EXISTS` | the event row |
| `bronze.customers_current` | keyed `MERGE` | `customer_id` |
| Silver typed tables | keyed `MERGE` | business key |
| `silver.customer_history` | `MERGE` closes, then `INSERT ... WHERE NOT EXISTS` opens | `customer_id` + `valid_from` |
| Gold dimensions | keyed `MERGE` | `customer_sk`, `product_id`, `store_id` |
| `gold.dim_date` | `INSERT` of missing days only | `date_key` |
| `gold.fact_sales` | `MERGE` of the touched orders | `order_id` + `line_number` |
| Optional MLVs | `CREATE OR REPLACE MATERIALIZED LAKE VIEW` | group or `customer_sk` |
| `lab_ops.cdf_watermarks` | `MERGE` after the target write | `source_table` + `target_table` |

## 5. Bronze: keep the receipts

Tables in `bronze`, all with CDF:

- `customers_source`, `products`, `stores`, `orders`, `order_lines`: the five
  initial CSVs, created once.
- `customer_changes_source`: the change events. The first run creates it
  empty; it loads once after the change file lands.
- `customers_current`: the current customers, with the same columns as
  `customers_source`. It starts as a copy of it; then the events apply: `U`
  updates, `I` inserts, `D` deletes.

Every source column stays STRING. Add exactly three audit columns:

| Column | Type | Value |
|---|---|---|
| `_ingested_at` | TIMESTAMP | `current_timestamp()` |
| `_source_file` | STRING | `regexp_replace(input_file_name(), '[?].*$', '')`, ends with the CSV path |
| `_batch_id` | STRING | one `uuid()` per run, kept in a session variable |

For `D`, first stamp the event's `effective_at` on the row with one `MERGE`,
then remove it with a second `MERGE ... WHEN MATCHED THEN DELETE`. This keeps
the business date in the change feed.

## 6. Silver: keep every customer version

Tables in `silver`, all with CDF, read from the Bronze change feed:

| Table | Columns |
|---|---|
| `dim_product` | `product_id`, `sku`, `product_name`, `category`, `list_price` DECIMAL(18,2) |
| `dim_store` | `store_id`, `store_name`, `city`, `country` |
| `orders` | `order_id`, `customer_id`, `store_id`, `order_ts` TIMESTAMP, `channel` |
| `order_lines` | `order_id`, `line_number` INT, `product_id`, `quantity` INT, `unit_price` DECIMAL(18,2), `discount` DECIMAL(6,4) |
| `customer_history` | `customer_sk` BIGINT, `customer_id`, `full_name`, `email`, `city`, `loyalty_tier`, `valid_from` TIMESTAMP, `valid_to` TIMESTAMP, `is_current` BOOLEAN, `source_commit_version` BIGINT |

Columns without a type are STRING.

`customer_history` is SCD2:

- `customer_sk = xxhash64(customer_id, valid_from)`: unique, never null, and
  the same version always gets the same key.
- The first load opens six versions with `valid_from = effective_at`.
- A version is valid from `valid_from` up to, not including, `valid_to`. An
  open version ends at `9999-12-31 00:00:00`.
- `U`: close the current version at the event's `effective_at` and open a new
  one. `I`: open one version. `D`: close the current version, open nothing.
- A closed version keeps its attributes and key.
- `source_commit_version` is the Bronze commit version that produced the row.

## 7. Gold: link each sale to the right version

Tables in `gold`, read from the Silver change feed, with table and column
comments:

| Table | Content |
|---|---|
| `dim_customer` | Every row of `silver.customer_history`, same columns, keyed on `customer_sk` |
| `dim_product`, `dim_store` | Same as Silver |
| `dim_date` | `date_key` INT (`yyyyMMdd`), `date` DATE, `year` INT, `month` INT, `day_of_week` INT (1 = Sunday); every day from the first to the last order date |
| `fact_sales` | One row per order line (see below) |

`fact_sales` columns: `order_id`, `line_number` INT, `date_key` INT,
`customer_sk` BIGINT, `product_id`, `store_id`, `channel`, `quantity` INT,
`unit_price` DECIMAL(18,2), `discount` DECIMAL(6,4), `net_amount`
DECIMAL(18,2).

- Take the customer version where
  `o.order_ts >= c.valid_from AND o.order_ts < c.valid_to`.
- `net_amount = quantity * unit_price * (1 - discount)`, rounded half up to
  two decimals per line.
- Recompute only the orders touched by the `orders` or `order_lines` change
  feed. Remove lines that were deleted in Silver with
  `WHEN NOT MATCHED BY SOURCE`, limited to those touched orders.

### Watermarks

A watermark is a bookmark: the last change version a layer processed.

```text
lab_ops.cdf_watermarks(source_table STRING, target_table STRING, last_processed_version BIGINT)
```

| Layer | Five pairs (source → target) |
|---|---|
| Silver | `bronze.products` → `silver.dim_product`, `bronze.stores` → `silver.dim_store`, `bronze.orders` → `silver.orders`, `bronze.order_lines` → `silver.order_lines`, `bronze.customers_current` → `silver.customer_history` |
| Gold | `silver.customer_history` → `gold.dim_customer`, `silver.dim_product` → `gold.dim_product`, `silver.dim_store` → `gold.dim_store`, `silver.orders` → `gold.fact_sales`, `silver.order_lines` → `gold.fact_sales` |

For each pair:

1. Read the watermark (no row yet means a first load from version 0).
2. Read the source's latest change version.
3. Read the change feed after the watermark, skip `update_preimage` rows and
   keep the latest change per key.
4. Write the target, then set the watermark to the latest version.

Missing history is an error: never skip changes by moving a watermark.

## 8. Materialized lake views (optional)

Challenge 05 adds two real `CREATE OR REPLACE MATERIALIZED LAKE VIEW`
definitions over Silver, in `gold`. Not tables, not ordinary views. The
schema-enabled lakehouse is required. Neither the core pipeline nor the
semantic model depends on these views.

Build them after the November change has passed through the core pipeline.
Leave that pipeline unchanged. After later source changes, refresh the views
separately before querying them.

| View | Columns | Rules |
|---|---|---|
| `gold.sales_daily` | `date_key` INT, `store_id`, `channel`, `sales_lines` BIGINT, `units` BIGINT, `net_amount` DECIMAL(18,2) | `silver.orders` joined to `silver.order_lines`, grouped by date, store and channel. `net_amount` sums the per-line rounded amounts. |
| `gold.customer_current` | `customer_sk`, `customer_id`, `full_name`, `email`, `city`, `loyalty_tier`, `valid_from` | Current rows of `silver.customer_history` |

Each view has `CONSTRAINT ... CHECK (...) ON MISMATCH FAIL` rules, such as
non-null keys and positive units.

## 9. Expected results

| Check | Before the change batch | After the change batch |
|---|---|---|
| Chloe now | Utrecht, Plus | Amsterdam, Premium |
| Chloe on order `O1003` (11 October 2026) | Utrecht, Plus | Utrecht, Plus |
| Customer versions (`customer_history`, `dim_customer`) | 6 | 8 (6 current, 2 closed) |
| Current customers (`bronze.customers_current`, or `gold.dim_customer` filtered to `is_current`) | 6 | 6 (C007 joins, C002 leaves) |
| Sales lines / units / net sales | 9 / 16 / 516.73 | 9 / 16 / 516.73 |
| Optional `sales_daily` groups | 7 | 7 |
| Watermark rows | 5 after Silver, 10 after Gold | 10, each at its source's latest version |

The optional `gold.customer_current` view has the same six current customers.
The core "Chloe now" query uses `gold.dim_customer` filtered to `C003` and
`is_current = 1` in the SQL analytics endpoint; O1003 joins the fact to
`gold.dim_customer` on `customer_sk`, without a current-only filter.

The fixed check in each notebook prints one of these lines:

```text
PASS: bootcamp <stage> contract, initial load (fixed read-only checks)
PASS: bootcamp <stage> contract, after the customer change batch (fixed read-only checks)
```

Then `bootcamp <stage> rows validated: ...` with the row count of every table
it read. Bronze, Silver and Gold also print one of these:

```text
PASS: bootcamp <stage> was built or brought to contract by this run
PASS: bootcamp <stage> was already current and the rerun changed nothing
```
