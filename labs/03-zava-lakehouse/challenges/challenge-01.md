# Challenge 01: Create the lakehouse and Bronze

**[Home](../Readme.md)** - [Previous Challenge](challenge-00.md) - [Next Challenge](challenge-02.md)

> ⏱️ About 13 minutes · **Story so far:** Zava's first data has arrived: six customers and their October orders. Chloe still lives in Utrecht and is a Plus member.

## Goal

Create the lakehouse `lh_bootcamp` with Zava's starter files, then build the Bronze notebook that keeps every file exactly as it arrived.

## Prompts

Paste the prompts one at a time. After each plan, reply `approve`, `change: <what>` or `stop`.

### Create the lakehouse (03)

```text
03. My Fabric workspace is "<your workspace name>". Create a lakehouse called lh_bootcamp with schemas turned on, upload the five starter CSV files and add an empty "changes" folder for later. Show me your plan first.
```

Replace `<your workspace name>` with the **Fabric workspace** value from your lab dashboard, as in prompt 02. Copilot shows the lakehouse and files it will create and leaves the items from Labs 02 and 04 alone. Reply `approve`. In Fabric, `lh_bootcamp` then shows five files under **Files › bootcamp › initial** and an empty **changes** folder.

### Build Bronze (04)

```text
04. Build the Bronze notebook nb_bootcamp_bronze. Load the five CSV files into Bronze tables exactly as they arrive (every value stays text) and add three audit columns: load time, source file and batch ID. Show me only the plan, not the code. Don't run it.
```

Reply `approve`. Copilot saves the notebook and gives its link. Open it, start a **New high concurrency session** from the **Run** tab's session dropdown, then select **Run all**.

> 💡 **While you wait:** the first Spark start can take a few minutes. You can paste prompt 05 to prepare Silver now; wait for Bronze's PASS lines before running Silver.

## Success criteria

- `lh_bootcamp` has five files under **Files › bootcamp › initial** and an empty **changes** folder.
- The `bronze` schema has seven tables: `customers_source`, `products`, `stores`, `orders`, `order_lines`, `customer_changes_source` (empty until Challenge 04) and `customers_current`.
- The last cell of `nb_bootcamp_bronze` shows:

```text
PASS: bootcamp bronze contract, initial load (fixed read-only checks)
bootcamp bronze rows validated: bronze.customers_current=6, bronze.customers_source=6, bronze.order_lines=9, bronze.orders=7, bronze.products=4, bronze.stores=2
PASS: bootcamp bronze was built or brought to contract by this run
```

## Learning resources

- [Lakehouse overview](https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-overview)
- [Lakehouse schemas](https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-schemas)
- [Develop, execute and manage notebooks](https://learn.microsoft.com/en-us/fabric/data-engineering/how-to-use-notebook)

Stuck? See [If something goes wrong](../Readme.md#if-something-goes-wrong).
