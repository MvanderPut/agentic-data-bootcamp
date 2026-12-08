# Challenge 02: Silver: keep every customer version

**[Home](../Readme.md)** - [Previous Challenge](challenge-01.md) - [Next Challenge](challenge-03.md)

> ⏱️ About 7 minutes · **Story so far:** Chloe still lives in Utrecht. Now you build the dated address book, so her move in Challenge 04 won't overwrite the past.

## Goal

Build the Silver notebook. It reads only what changed in Bronze, gives every column its proper type and keeps a dated version of every customer.

## Prompts

Paste the prompts one at a time. After each plan, reply `approve`, `change: <what>` or `stop`.

### Build Silver (05)

```text
05. Build the Silver notebook nb_bootcamp_silver. Read only what changed in Bronze, give every column its proper type and keep a dated history of every customer version, so a move never overwrites the past. Explain the customer key in plain words. Show me only the plan, not the code. Don't run it.
```

You can prepare Silver while Bronze runs. Once Bronze shows PASS, open `nb_bootcamp_silver`, pick your existing high concurrency session in the **Run** tab's session dropdown and select **Run all**.

> 💡 **While you wait:** the watermark table in `lab_ops` is Silver's bookmark: it remembers which Bronze changes it already processed.

## Success criteria

- Chloe (C003) has exactly one version: Utrecht, Plus.
- The last cell of `nb_bootcamp_silver` shows:

```text
PASS: bootcamp silver contract, initial load (fixed read-only checks)
bootcamp silver rows validated: lab_ops.cdf_watermarks=5, silver.customer_history=6, silver.dim_product=4, silver.dim_store=2, silver.order_lines=9, silver.orders=7
PASS: bootcamp silver was built or brought to contract by this run
```

## Learning resources

- [Delta Lake change data feed](https://docs.delta.io/delta-change-data-feed/)
- [Delta Lake table deletes, updates and merges](https://docs.delta.io/delta-update/)
- [Slowly changing dimension type 2](https://learn.microsoft.com/en-us/fabric/data-factory/slowly-changing-dimension-type-two)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
