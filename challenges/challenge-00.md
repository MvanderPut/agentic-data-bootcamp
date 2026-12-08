# Challenge 00: Lab 00 - Your bootcamp environment

**[Home](../Readme.md)** - [Next Challenge](challenge-01.md)

## Goal

Lab 00 is the organizers' provisioning lab: it deployed everything you need for the whole bootcamp
before the first session. There is nothing for you to build here. Get to know your environment and
check that you can reach it.

## What Lab 00 prepared for you

| For | What you have | Your access |
|---|---|---|
| Labs 02, 03 and 04 | Your own Fabric workspace on your own F2 capacity | Contributor in the workspace |
| Lab 05 | Shared Azure SQL, PostgreSQL and Cosmos DB databases with a slow workload | Read-only |
| Lab 06 | Your own Cosmos DB account and Foundry model endpoints | Read and write your own data |
| Every lab | Your lab account (Microsoft 365 E5, including Power BI Pro) | Reader on your own Azure resource group |

Your organizers arranged your GitHub Copilot seat separately. AI credits are provided.

To save cost, your F2 capacity is **paused** and the Lab 05 PostgreSQL server is **stopped** outside
the sessions. Your organizers activate them when a session needs them. You cannot pause, resume or
resize anything yourself, and you don't need to.

## Your lab dashboard

The values the labs ask for are on your dashboard:

| Dashboard value | Used in |
|---|---|
| `Fabric workspace`, `Fabric workspace URL`, `Fabric workspace role` | Labs 02, 03, 04 |
| `Fabric capacity`, `Fabric capacity SKU`, `Fabric capacity region` | Labs 02, 03, 04 |
| `Lab 05 resource group`, `Lab 05 SQL server`, `Lab 05 SQL database`, `Lab 05 PostgreSQL host`, `Lab 05 PostgreSQL database`, `Lab 05 Cosmos DB endpoint`, `Lab 05 Cosmos DB database` | Lab 05 |
| `CosmosAccountName`, `CosmosEndpoint`, `CosmosDatabase`, `FoundryEndpoint`, `OpenAIEndpoint`, `ChatDeploymentName`, `EmbeddingDeploymentName`, `EmbeddingDimensions`, `Region` | Lab 06 |

## Actions

* Get the lab files. Recommended: on the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp), select
  **Code** > **Codespaces** > **Create codespace on main**. The codespace has every lab's tools preinstalled; for each session, select
  **File** > **Open Folder…** and open that lab's folder, for example
  `/workspaces/agentic-data-bootcamp/labs/05-db-ai-engineering/`. Alternatively, download and extract
  the Student ZIP or clone the repository. Each lab is a folder under `labs/`.
* Open your **Fabric workspace URL** in a private browser window and sign in with your lab account.
  The workspace may be empty or hold items from labs you already did.
* Optional: in a terminal, run `az login --use-device-code` (open https://microsoft.com/devicelogin in a private browser window, enter the code and sign in with your lab account). You see one subscription, with read-only access to your own
  resource group.

## Success criteria

* You can open your Fabric workspace with your lab account.
* You know which dashboard values each lab uses and where its folder is.

## For organizers

Lab 00 is the console deployment itself; it needs no configuration. Its runbook covers the console
schedule, activation and pausing with the Azure CLI, cost and cleanup:
[labautomation/README.md](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labautomation/README.md).
