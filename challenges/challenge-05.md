# Challenge 05: Lab 05 - AI-assisted database engineering

**[Home](../Readme.md)** - [Previous Challenge](challenge-04.md) - [Next Challenge](challenge-06.md)

## Goal

Customers say checkout pages are slow. Find the database under pressure, work out which query causes
it, improve it with GitHub Copilot as your pair, and prove the improvement with evidence:
**monitor → investigate → optimize → verify**, on Azure SQL Database, Azure Database for PostgreSQL or
Azure Cosmos DB.

## When it runs

During its session: the organizers start the shared PostgreSQL server for it. The databases are
shared and read-only for you, so nothing you try can break them.

## Actions

Follow the [participant guide](../labs/05-db-ai-engineering/docs/participant-guide.md) at
`labs/05-db-ai-engineering/docs/participant-guide.md`
([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/05-db-ai-engineering/docs/participant-guide.md)).
Recommended: create a GitHub Codespace on main (tools preinstalled) and open the folder
`/workspaces/agentic-data-bootcamp/labs/05-db-ai-engineering/` with **File** > **Open Folder…**;
or open the `labs/05-db-ai-engineering` folder from the extracted Student ZIP in VS Code. Then sign in
with `az login --use-device-code` and your lab account.

* Step 1, monitor: find the resource under pressure in Database Hub or the Azure portal metrics.
* Step 2, investigate and optimize: choose Track A (SQL), B (PostgreSQL) or C (Cosmos DB).
* Step 3, verify: same rows, less work, and what Copilot observed versus inferred.

## Success criteria

* Your track's proof reports `PASS` or the same rows with fewer logical reads, buffers or request units.
* You can explain the trade-offs of your change and where Copilot was right or wrong.
