# Challenge 03: Lab 03 - Zava lakehouse

**[Home](../Readme.md)** - [Previous Challenge](challenge-02.md) - [Next Challenge](challenge-04.md)

## Goal

Build a Microsoft Fabric lakehouse with GitHub Copilot as your agent: keep Zava's source files in
Bronze, every dated customer version in Silver and link each sale to the customer version valid at
purchase in Gold. Then let one pipeline carry Chloe's November move through all three layers
without rewriting history. Optionally add materialized lake views, let Project Osmos build the same
lakehouse, or put a semantic model and Fabric IQ on top.

## When it runs

During its session, while your organizers have your F2 capacity active; the optional challenges
need the active capacity too. A GitHub Codespace has every tool preinstalled; on your own machine
you need the tools from Lab 01. Lab 03 uses the same workspace as Labs 02 and 04 and creates only
its own items (`lh_bootcamp`, `nb_bootcamp_bronze`, `nb_bootcamp_silver`, `nb_bootcamp_gold`,
`pl_bootcamp_build` and, in the optional challenges, `nb_bootcamp_mlv`, `osmos_*`,
`sm_bootcamp_sales` and `rpt_bootcamp_sales`).

## Actions

Open a GitHub Codespace (recommended: every tool is preinstalled): on the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp) select **Code** → **Codespaces** → **Create codespace on main**, open the folder `/workspaces/agentic-data-bootcamp/labs/03-zava-lakehouse/` (**File** → **Open Folder…**) and sign in to Azure in its terminal with `az login --use-device-code` and your lab account. On your own machine, download and extract the Student ZIP instead and open the same lab folder. Then open the [lab overview](../labs/03-zava-lakehouse/Readme.md) ([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/03-zava-lakehouse/Readme.md)), start Copilot **in that lab folder** and work through its challenges in order:

* [Challenge 00: Get ready](../labs/03-zava-lakehouse/challenges/challenge-00.md): your Codespace or
  laptop, the Fabric skills for Copilot, sign-in and a read-only access check.
* [Challenge 01: Create the lakehouse and Bronze](../labs/03-zava-lakehouse/challenges/challenge-01.md):
  `lh_bootcamp`, the starter files and `nb_bootcamp_bronze`.
* [Challenge 02: Silver: keep every customer version](../labs/03-zava-lakehouse/challenges/challenge-02.md):
  `nb_bootcamp_silver`.
* [Challenge 03: Gold: link each sale to the right customer version](../labs/03-zava-lakehouse/challenges/challenge-03.md):
  `nb_bootcamp_gold`.
* [Challenge 04: Chloe moves: the pipeline and the November change](../labs/03-zava-lakehouse/challenges/challenge-04.md):
  `pl_bootcamp_build` and Chloe's move.
* Optional: [Challenge 05: Materialized lake views](../labs/03-zava-lakehouse/challenges/challenge-05.md):
  `nb_bootcamp_mlv`.
* Optional: [Challenge 06: Project Osmos](../labs/03-zava-lakehouse/challenges/challenge-06.md): one
  Osmos task builds and runs the same lakehouse as `osmos_*` items.
* Optional: [Challenge 07: Semantic model and Fabric IQ](../labs/03-zava-lakehouse/challenges/challenge-07.md):
  `sm_bootcamp_sales`, a question for Fabric IQ and, as a bonus, the report `rpt_bootcamp_sales`.

The optional challenges don't depend on each other; do them when time allows, while your capacity is
active.

## Success criteria

* Each notebook's fixed checks print `PASS`: Bronze has 6 customers, 4 products, 2 stores, 7 orders
  and 9 order lines; Gold has 9 facts, 16 units and 516.73 net sales.
* All three steps of `pl_bootcamp_build` show **Succeeded** with post-change `PASS` output: 8
  customer versions, 6 current customers, and Gold still at 9 facts, 16 units and 516.73 net.
* After the change batch, Chloe's current profile is Amsterdam / Premium while order O1003 still
  points to Utrecht / Plus.
