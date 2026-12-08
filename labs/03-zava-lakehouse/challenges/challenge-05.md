# Challenge 05: Optional: Materialized lake views

**[Home](../Readme.md)** - [Previous Challenge](challenge-04.md) - [Next Challenge](challenge-06.md)

> ⏱️ When time allows, while your capacity is active · **Story so far:** Chloe is now in Amsterdam, but her October order still belongs to Utrecht. Your core lakehouse already answers both questions.

## Goal

Add two materialized lake views (MLVs): stored query results you can refresh from the source tables. One summarizes daily sales; the other lists current customers. Built-in quality rules stop a refresh if the results break the rules.

**You need:** Challenge 04 completed and the schema-enabled `lh_bootcamp` you already created. No other optional challenge is required.

## Prompt

### Build the lake views (10)

```text
10. Build the optional notebook nb_bootcamp_mlv with two materialized lake views on the current Silver data: daily sales per date, store and channel, and the current version of every customer. Add quality rules that stop the refresh when data looks wrong. Leave my three-step pipeline unchanged. Show me only the plan, not the code. Don't run it.
```

Reply `approve`, `change: <what>` or `stop`. Copilot saves the notebook and gives you its link.

After Challenge 04 passes and no job is running, open `nb_bootcamp_mlv`. In the **Run** tab's session dropdown, pick your existing high concurrency session if it is still available; otherwise select **New high concurrency session**. Select **Run all** and check the output under the last cell.

In `lh_bootcamp`, select **Manage materialized lake views** to see the lineage back to Silver.

> 💡 **Keep them fresh:** the core pipeline does not refresh these optional views. After later source changes, refresh them before querying them. For recurring refresh, use **Lakehouse → Materialized lake views → Manage → Schedules**.

## Success criteria

- The last cell shows the post-change result, because the November file has already been processed:

```text
gold.sales_daily: materialized lake view definition confirmed
gold.customer_current: materialized lake view definition confirmed
PASS: bootcamp mlv contract, after the customer change batch (fixed read-only checks)
bootcamp mlv rows validated: gold.customer_current=6, gold.sales_daily=7, silver.customer_history=8, silver.order_lines=9, silver.orders=7
```

- Daily sales have seven groups and total 516.73; the current-customer view has six rows, including Chloe as Amsterdam, Premium.
- `pl_bootcamp_build` still has only Bronze, Silver and Gold. Your core tables and their history are unchanged.

## Learning resources

- [Materialized lake views overview](https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/overview-materialized-lake-view)
- [Data quality in materialized lake views](https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/data-quality)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
