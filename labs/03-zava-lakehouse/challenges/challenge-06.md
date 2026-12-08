# Challenge 06: Optional: Project Osmos

**[Home](../Readme.md)** - [Previous Challenge](challenge-05.md) - [Next Challenge](challenge-07.md)

> ⏱️ When time allows, while your capacity is active · **Story so far:** Your lakehouse works. Now let one AI agent task build the same thing from scratch, next to yours.

## Goal

Let one Project Osmos task build and run the Bronze, Silver and Gold notebooks, create a pipeline, apply Chloe's move and test it. Everything stays in the same workspace as your own build, with the `osmos_` prefix: `osmos_lh_bootcamp`, the three `osmos_nb_*` notebooks and `osmos_pl_bootcamp_build`. You approve the whole flow once. Your own lakehouse, notebooks and pipeline stay untouched, and so do the items from Labs 02 and 04. The optional lake views aren't part of this build.

**You need:**

- Challenges 01–04 finished, with all three pipeline steps **Succeeded**. Challenge 05 is not required.
- Access to Project Osmos. Its `project-osmos` skill comes with the Fabric skills you added in Challenge 00. See [Project Osmos](https://github.com/microsoft/project-osmos) for details.
- The Azure CLI signed in with your lab account as the default (`az account show`). Osmos uses that account to sign in.
- Your capacity active for at least the next hour or two. Osmos often runs more than an hour on an F2, and a capacity that is paused after the session stops it.

## Prompts

Paste the prompt, then reply `approve`, `change: <what>` or `stop` to the plan.

### Let Osmos build it (11)

```text
11. Use Project Osmos to build and run Bronze, Silver and Gold in the same workspace "<workspace name>", using osmos_lh_bootcamp and notebooks osmos_nb_bronze, osmos_nb_silver and osmos_nb_gold. Once all three pass, create osmos_pl_bootcamp_build to run them in that order. Upload the November customer_changes.csv to Files/bootcamp/changes/ in osmos_lh_bootcamp, then run the pipeline and check Chloe's current and historical details using the Gold tables. Don't build lake views. Use osmos_ for every new item and leave my original items alone. Show only the plan first; one approval covers the whole flow.
```

Replace `<workspace name>` with the **Fabric workspace** value from your lab dashboard, then reply `approve` once. Your organizers administer your capacity, so Copilot may not be able to read its size: if it asks, confirm that it's the F2 capacity from your dashboard, not a trial. Copilot creates `osmos_lh_bootcamp` with the same starter files, starts one Osmos task and gives you a link to follow it in Fabric. Osmos builds and runs the three notebooks, creates `osmos_pl_bootcamp_build`, puts the November change file in place, runs the pipeline and checks Chloe in the Gold tables. When it finishes, Copilot double-checks the result and gives you the links. No more approval pauses. Ask Copilot "How is my Osmos task doing?" at any time.

> ⚠️ Don't run your own notebooks or pipeline while Osmos or its pipeline runs: one workload at a time per workspace. Preparing a new notebook is fine.

> 💡 **Cost:** Osmos keeps Spark and AI agents busy for a while (often more than an hour). Spark compute shows in the Microsoft Fabric Capacity Metrics app (for capacity admins; in the bootcamp, your organizers), and AI tokens on the Project Osmos consumption page. On a small capacity such as F2, Osmos can be throttled and other work in the same capacity slows down; a larger capacity runs it much more smoothly.

## Success criteria

- Osmos finishes, and your workspace holds `osmos_lh_bootcamp` and the notebooks `osmos_nb_bronze`, `osmos_nb_silver` and `osmos_nb_gold`, each marked "Created by Project Osmos" and bound to `osmos_lh_bootcamp`.
- Each Osmos notebook passes the initial load. After the change file lands, all three steps of `osmos_pl_bootcamp_build` show **Succeeded**, with post-change PASS output.
- In `osmos_lh_bootcamp`, Chloe is now Amsterdam, Premium, and was Utrecht, Plus for O1003 on 11 October 2026.
- There are 8 customer versions and 6 current customers; sales stay at 9 lines, 16 units and 516.73.
- Your own `lh_bootcamp`, `nb_bootcamp_*` notebooks and `pl_bootcamp_build` are unchanged.
- Compare the Osmos notebooks and pipeline with the ones you built in Challenges 01–04.

## Learning resources

- [Project Osmos](https://github.com/microsoft/project-osmos)
- [Data engineering agent best practices](https://learn.microsoft.com/en-us/fabric/data-engineering/data-engineering-agent-best-practices)
- [Microsoft Fabric Capacity Metrics app](https://learn.microsoft.com/en-us/fabric/enterprise/metrics-app)
