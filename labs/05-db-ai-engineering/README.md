# From Database Operations to AI-Assisted Database Engineering

A hands-on lab (60 to 90 minutes) for database developers and administrators. Participants start in
[Database Hub](https://learn.microsoft.com/fabric/database/hub/overview), spot a database under
pressure, then use GitHub Copilot to investigate a deliberately slow workload on **Azure SQL
Database**, **Azure Database for PostgreSQL** or **Azure Cosmos DB**. They prove their fix with
evidence: **monitor → investigate → optimize → verify**.

- **Participants:** [docs/participant-guide.md](docs/participant-guide.md) covers sign-in, tools and the three tracks.
- **Organizers:** [docs/facilitator-guide.md](docs/facilitator-guide.md) covers the one-time preparation, the event-day runbook and costs.

> **In the Agentic Data Bootcamp** this is Lab 05. The MicroHack console deploys the shared environment
> (Lab 00), your dashboard shows its host names, and you sign in with your lab account. PostgreSQL and
> the background workload run only while the organizers have the lab active for its session.

![How the lab works: the participant's journey, the architecture, the three tracks and the facilitator's runbook](docs/lab-walkthrough.png)

To edit the diagram, open [docs/lab-walkthrough.excalidraw](docs/lab-walkthrough.excalidraw) in Excalidraw.
The diagram shows the lab's original standalone setup (facilitator-created accounts with Temporary
Access Passes and subscription Reader). In the bootcamp the console creates the accounts, and
participants get Reader on the Lab 05 resource group only.

## How the lab works

```mermaid
flowchart LR
    subgraph Participants["Participants (Entra lab accounts)"]
        Hub["Database Hub<br/>Fabric Free licence"]
        Tools["VS Code + GitHub Copilot<br/>Copilot CLI + Database Hub plugin"]
    end
    subgraph RG["One shared resource group"]
        SQL["Azure SQL Database<br/>serverless, auto-pause"]
        PG["Azure Database for PostgreSQL<br/>flexible server"]
        COS["Azure Cosmos DB for NoSQL<br/>free tier when available"]
    end
    Workload["Facilitator workload<br/>slow queries on every engine"] --> SQL & PG & COS
    Hub -- "Reader on the Lab 05 resource group" --> RG
    Tools -- "Read-only database roles<br/>Microsoft Entra sign-in" --> SQL & PG & COS
```

- **One shared environment for everyone.** Participants never change the shared databases: SQL
  participants rewrite a query and prove it returns the same rows, PostgreSQL participants test
  hypothetical indexes (hypopg) that exist only in their session, and Cosmos DB participants compare
  against a pre-built tuned container. They compare logical reads, buffers and request units (RU)
  rather than timings, so 40 people on one database don't distort the results.
- **Microsoft Entra ID only.** No database passwords or account keys exist. Participants get
  Reader on the Lab 05 resource group (never the subscription, which holds other participants'
  resources) and read-only database roles.
- **Pay only when it runs.** The console deploys days ahead and leaves PostgreSQL stopped: serverless
  Azure SQL pauses itself and Cosmos DB uses the free tier when it can. Starting PostgreSQL is all the
  lab needs before the session.

## Organizer quick start

The console deployment (Lab 00) does everything this lab needs before the event, with no
configuration: it deploys the three databases, loads the data, turns on monitoring, gives every
participant a read-only login and leaves PostgreSQL stopped. Participants who join later get their
logins when the deployment is rerun.

On the day, start PostgreSQL 60 to 90 minutes before the session and stop it afterwards with the
Azure CLI commands in the [Lab 00 runbook](../../labautomation/README.md#on-the-day-azure-cli), or
ask GitHub Copilot to run them. The [facilitator guide](docs/facilitator-guide.md) covers the optional
facilitator steps: a background workload for the monitoring charts, a smoke test and applying the
PostgreSQL index live.

## Cost at a glance

Retail list prices in USD (Sweden Central and West Europe, November 2026), shared environment for all participants:

| | Running | Paused |
|---|---|---|
| Azure SQL Database, 2 vCores | about $0.57 per vCore-hour of actual use (serverless) | storage only, about $0.03/day |
| PostgreSQL flexible server, D2ds_v5 | $5.09/day | storage only, about $0.15/day |
| Cosmos DB, 2 × 400 RU/s | $0 with the free tier, otherwise $1.54/day | cannot pause |

The lab costs roughly $5 to $10 on the session day and cents per day while paused. Database Hub
itself is free: participants only need a free Fabric licence.

## Repository layout

| Path | Contents |
|---|---|
| `scripts/` | Organizer access to the console deployment, smoke test, start/stop with the workload |
| `sql/`, `postgresql/`, `cosmosdb/` | Participant exercises per engine; `facilitator/` folders hold the organizers' scripts for the day |
| `workload/` | Background workload that gives Database Hub real signals |
| `.github/copilot-instructions.md` | Guardrails for Copilot: read-only, evidence first |
| `docs/` | Facilitator and participant guides |
| `participant.env.example` | Template for a participant's `.env.lab`, filled in from the dashboard |

The shared environment's Bicep template is
[`labautomation/lab05-shared.bicep`](../../labautomation/lab05-shared.bicep) in the bootcamp repository;
the data and participant logins come from
[`labautomation/lab05-data-helpers.ps1`](../../labautomation/lab05-data-helpers.ps1) and the scripts in
[`labautomation/lab05`](../../labautomation/lab05).
Adapted from [db-ai-engineering-bootcamp](https://github.com/Natethebuilder/db-ai-engineering-bootcamp),
which also deploys the lab without the console.
