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
  Azure SQL pauses itself and Cosmos DB uses the free tier when it can. One command wakes everything
  before the session.

## Organizer quick start

The console deployment (Lab 00) creates the environment with the organizer group as database
administrator and PostgreSQL stopped. From this folder, signed in to the Azure CLI as an organizer
(PowerShell 7, Azure CLI, Python 3.11+ and the Microsoft ODBC Driver 18 for SQL Server):

```powershell
python -m venv .venv
.venv/Scripts/python -m pip install -r workload/requirements.txt     # macOS/Linux: .venv/bin/python
az login --tenant <tenant-id>

./scripts/use-console-environment.ps1 -SubscriptionId <subscription>  # writes .env.lab
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Activate -Scope Lab05 -SubscriptionId <subscription>
.venv/Scripts/python scripts/setup_lab.py --participants-from-azure   # data, monitoring, access
.venv/Scripts/python scripts/smoke_test.py                            # verify every track
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Pause -Scope Lab05 -SubscriptionId <subscription>
```

On the event day run `./scripts/lab-power.ps1 -Action Start` 60 to 90 minutes before the session and
`./scripts/lab-power.ps1 -Action Stop` afterwards. See the bootcamp's
[Lab 00 runbook](../../labautomation/README.md) for the console deployment and cleanup.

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
| `scripts/` | Console environment settings, setup, smoke test, start/stop |
| `sql/`, `postgresql/`, `cosmosdb/` | Participant exercises per engine; `facilitator/` folders hold setup and grants |
| `workload/` | Background workload that gives Database Hub real signals |
| `.github/copilot-instructions.md` | Guardrails for Copilot: read-only, evidence first |
| `docs/` | Facilitator and participant guides |
| `participant.env.example` | Template for a participant's `.env.lab`, filled in from the dashboard |

The shared environment's Bicep template is
[`labautomation/lab05-shared.bicep`](../../labautomation/lab05-shared.bicep) in the bootcamp repository.
Adapted from [db-ai-engineering-bootcamp](https://github.com/Natethebuilder/db-ai-engineering-bootcamp),
which also deploys the lab without the console.
