# Challenge 04: Chloe moves: the pipeline and the November change

**[Home](../Readme.md)** - [Previous Challenge](challenge-03.md) - [Next Challenge](challenge-05.md)

> ⏱️ About 17 minutes · **Story so far:** On 2 November Chloe moves to Amsterdam and becomes Premium. Time to see your lakehouse handle it.

## Goal

Connect the Bronze, Silver and Gold notebooks in one pipeline, then let Chloe's move flow through all three layers. Her October order must stay a Utrecht, Plus sale. Lake views are optional and aren't needed here.

## Prompts

Paste the prompts one at a time. After each plan, reply `approve`, `change: <what>` or `stop`.

### Build the pipeline (07)

```text
07. Create a pipeline pl_bootcamp_build that runs my three notebooks one after the other: Bronze, Silver, then Gold. Don't include lake views, schedule it or run it.
```

Once Bronze, Silver and Gold have shown PASS, reply `approve`, then open `pl_bootcamp_build`. It shows three notebook steps in a row, joined by green "on success" arrows. Don't run it yet.

### Chloe moves (08–09)

```text
08. Chloe has moved! Upload the November customer change file to the "changes" folder of lh_bootcamp. Don't run anything.
```

When Copilot confirms the upload, open `pl_bootcamp_build` and select **Run**. Allow several minutes: the pipeline starts its own Spark compute.

> 💡 **While it runs:** predict three answers. How many customer versions after the move? How many current customers? Does total net sales change?
>
> <details><summary>Answers</summary>
>
> 8 customer versions (Chloe's old and new versions, plus Guus), 6 current customers (Guus joins, Bram leaves), and total net sales stays 516.73.
>
> </details>

When all three steps show **Succeeded**, paste prompt 09. Each step runs a notebook whose last cell holds the checks, so three green steps mean three PASS results. To read a step's output: **Monitor** → the pipeline run → the step → **Item snapshots**.

```text
09. Who is Chloe (C003) now, and who was she when she placed order O1003? Use the Gold customer dimension for her current version and join the sale to its customer version for the purchase. Show me the SQL you used.
```

You have finished the core lab. Choose any optional challenge next: [Materialized lake views](challenge-05.md), [Project Osmos](challenge-06.md) or [Semantic model and Fabric IQ](challenge-07.md).

## Success criteria

- All three steps of `pl_bootcamp_build` show **Succeeded**, with these lines in their notebook outputs:

```text
PASS: bootcamp bronze contract, after the customer change batch (fixed read-only checks)
PASS: bootcamp silver contract, after the customer change batch (fixed read-only checks)
PASS: bootcamp gold contract, after the customer change batch (fixed read-only checks)
```

- Copilot answers that Chloe is now Amsterdam, Premium, and was Utrecht, Plus for O1003 on 11 October 2026.
- The finish line from the story: 8 customer versions, 6 current customers, and sales of 9 / 16 / 516.73, unchanged.

## Learning resources

- [Notebook activity](https://learn.microsoft.com/en-us/fabric/data-factory/notebook-activity)
- [Lakehouse SQL analytics endpoint](https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-sql-analytics-endpoint)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
