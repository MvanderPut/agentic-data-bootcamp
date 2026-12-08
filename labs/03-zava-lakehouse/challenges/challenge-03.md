# Challenge 03: Gold: link each sale to the right customer version

**[Home](../Readme.md)** - [Previous Challenge](challenge-02.md) - [Next Challenge](challenge-04.md)

> ⏱️ About 8 minutes · **Story so far:** Every customer has one dated version so far. Now you link each sale to the version that was valid on the order date.

## Goal

Build a Gold star schema: one sales row per order line, plus customer, product, store and date dimensions. Every sale points to the customer version that was valid when it happened.

## Prompts

Paste the prompts one at a time. After each plan, reply `approve`, `change: <what>` or `stop`.

### Build Gold (06)

```text
06. Build the Gold notebook nb_bootcamp_gold: a star schema with one fact row per order line and dimensions for customer, product, store and date. Link every sale to the customer version that was valid on the order date, and read only what changed in Silver. Show me only the plan, not the code. Don't run it.
```

Reply `approve`; Copilot can prepare Gold while Silver runs. Once Silver shows PASS, open `nb_bootcamp_gold`, pick your existing high concurrency session and select **Run all**.

> 💡 **While you wait:** the key rule is that a sale belongs to the customer version whose dates include the order date.

## Success criteria

- 9 sales lines, 16 units and 516.73 net sales.
- Order O1003 links to Chloe's Utrecht, Plus version.
- The last cell of `nb_bootcamp_gold` shows:

```text
PASS: bootcamp gold contract, initial load (fixed read-only checks)
bootcamp gold rows validated: gold.dim_customer=6, gold.dim_date=7, gold.dim_product=4, gold.dim_store=2, gold.fact_sales=9, lab_ops.cdf_watermarks=10, silver.customer_history=6, silver.order_lines=9, silver.orders=7
PASS: bootcamp gold was built or brought to contract by this run
```

## Learning resources

- [Understand star schema](https://learn.microsoft.com/en-us/power-bi/guidance/star-schema)
- [Dimensional modeling in Fabric Data Warehouse](https://learn.microsoft.com/en-us/fabric/data-warehouse/dimensional-modeling-overview)
- [Delta Lake change data feed](https://docs.delta.io/delta-change-data-feed/)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
