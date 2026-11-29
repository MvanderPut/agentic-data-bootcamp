# Lab 00: provisioning and lifecycle (organizers)

Lab 00 is the bootcamp's provisioning entry. Its only purpose is to deploy, through the MicroHack
console, everything participants need for the whole bootcamp, a few days before the first session,
and to leave the paid compute paused until you activate it. It follows the
[MicroHack lab automation contract](https://github.com/microsoft/MicroHack/blob/main/99-MicroHack-Template/labautomation/README.md).
The console publishes neither this folder nor its files to participants or coaches.

| File | Purpose |
| --- | --- |
| `lab-defaults.json` | Console settings: resource-group scope, 5 labs per subscription, licenses, regions, cost forecast, content preparation. |
| `bootcamp-settings.json` | Operator configuration for Lab 05 (organizer group, client IP ranges). Fill it in before importing. |
| `global-event-deploy.ps1` | Once per event: the shared Lab 05 database environment, left with PostgreSQL stopped. |
| `shared-deploy-lab.ps1` | Once per subscription: registers resource providers and logs a Fabric quota pre-flight. Creates nothing. |
| `deploy-lab.ps1` | Once per participant: F2 capacity, Fabric workspace, Lab 06 accounts, participant access, then pauses the capacity. |
| `participant.bicep`, `modules/` | The participant's F2 capacity (`fabric-capacity.bicep`) and Lab 06 Cosmos DB and Foundry accounts (`lab06-cosmos-foundry.bicep`). |
| `lab05-shared.bicep` | The shared Lab 05 Azure SQL Database, PostgreSQL flexible server and Cosmos DB account. |
| `bootcamp-lab-helpers.ps1` | REST helpers the hooks and the lifecycle script dot-source: throttling, long-running operations, Fabric, RBAC and power actions. |
| `organizer/Invoke-BootcampLifecycle.ps1` | Your activation tool: `Status`, `Activate` and `Pause` for the paid compute, run from your own machine. |

The hooks use only PowerShell 7, Az.Accounts and Az.Resources, which the console runner provides.
They need no Python, module installation or Azure CLI extension, never sign in and never switch
subscriptions.

## What each lab needs

| Lab | Uses | Provisioned by |
| --- | --- | --- |
| 00 Provisioning | Nothing for participants to do | This folder |
| 01 Foundations | The participant's own workstation and GitHub Copilot | Nothing (Copilot seats are arranged separately) |
| 02 Agentic AI for analysts | The participant's F2 and Fabric workspace | `deploy-lab.ps1` |
| 03 Zava lakehouse | The same F2 and workspace | `deploy-lab.ps1` |
| 04 Placeholder | The same F2 and workspace only | `deploy-lab.ps1` |
| 05 AI-assisted database engineering | The shared Lab 05 databases (read-only) | `global-event-deploy.ps1`, then your [Lab 05 preparation](#lab-05-preparation) |
| 06 Cosmos DB agentic AI | The participant's own Cosmos DB and Foundry accounts | `deploy-lab.ps1` |

Each participant gets **one** F2 capacity and **one** empty Fabric workspace on it, never a shared
capacity. Labs 02, 03 and 04 share that workspace; every lab names its own items, so their work
does not collide.

## What the hooks deploy

```mermaid
flowchart TD
    C[Console: participant resource group<br/>platform grants Owner + subscription Reader] --> G
    G["global-event-deploy.ps1 (once per event)<br/>Lab 05: SQL, PostgreSQL (stopped), Cosmos DB"] --> S
    S["shared-deploy-lab.ps1 (once per subscription)<br/>providers + Fabric quota pre-flight"] --> D
    D["deploy-lab.ps1 (once per participant)"] --> F[F2 capacity, admin: platform identity only]
    D --> W[Fabric workspace: participant = Contributor]
    D --> L6[Lab 06: Cosmos DB serverless + Foundry]
    D --> R[Participant: Reader on own group only<br/>platform Owner and subscription Reader removed]
    D --> P[Capacity paused]
    D --> H[Dashboard entries]
```

### Per participant (`deploy-lab.ps1`)

1. **Fabric capacity** `adbf2<hash>`, SKU **F2** only (the template allows no other SKU), in the
   first preferred region that offers F2. Its only capacity administrator is the deploying identity,
   the console's service principal, by object ID.
2. **Fabric workspace** `agentic-data-<lab user>-<hash>` on that capacity, Spark runtime 2.0, with the
   participant as **Contributor**: enough to create and run lakehouses, notebooks, pipelines, semantic
   models, reports and data agents, but not to change workspace access, settings or capacity. The
   name hashes the event and participant, so a rerun reuses it and a later event never inherits it.
3. **Lab 06 accounts**: a serverless Cosmos DB account (vector search, keys disabled) with database
   `cosmosbc` and containers `chats`, `products` and `test`, and a Foundry (`AIServices`) account with
   `gpt-5.4-mini` and `text-embedding-3-small` (GlobalStandard, capacity 10 each, no auto-upgrade).
   The Lab 06 source used `gpt-4.1-mini`, which Microsoft lists as Deprecated: new customers can no
   longer deploy it. `gpt-5.4-mini` is GA with a listed retirement date of 2027-09-21
   ([schedule](https://learn.microsoft.com/azure/foundry/openai/concepts/model-retirement-schedule),
   checked November 2026); the Lab 06 constitution now uses the version-free v1 API it supports.
4. **Azure access** (see [Access model](#access-model)).
5. **Pause**: the capacity ends **Paused**, unless it was already Active when the hook started
   because you had activated it. A failed run pauses it too.
6. **Dashboard entries**, emitted only after everything above succeeded. None is a secret:

| Name | Value |
| --- | --- |
| `Fabric workspace`, `Fabric workspace URL`, `Fabric workspace role` | Workspace name, `https://app.fabric.microsoft.com/groups/<id>`, `Contributor` |
| `Fabric capacity`, `Fabric capacity SKU`, `Fabric capacity region` | Capacity name (note: paused until you activate it), `F2`, region |
| `Region`, `CosmosAccountName`, `CosmosEndpoint`, `CosmosDatabase` | Lab 06 Cosmos DB values |
| `FoundryEndpoint`, `OpenAIEndpoint`, `ChatDeploymentName`, `EmbeddingDeploymentName`, `EmbeddingDimensions` | Lab 06 model values |
| `Lab Resource Group` | Only for `deploymentType: subscription`; the console shows `Resource Group Name` itself otherwise |

Reruns converge: a populated resource group is updated in place (the region-fallback helper is
only used on an empty group, because its recycle phase deletes the group), a paused capacity is
resumed for the update and paused again, the workspace and role assignments are reused, and an
existing Lab 06 account keeps its name and data.

### Per event (`global-event-deploy.ps1`)

The console runs this hook once, before any other hook, in the event's lowest-GUID subscription and
with every participant's object ID. It runs only because `estimatedGlobalDeploymentDailyCostsUsd` is
above 5 and its parameter block is unchanged; a failure stops the whole deployment. It deploys
`lab05-shared.bicep` into `rg-agentic-data-lab05-<hash>`:

- Azure SQL Database `checkoutdb` (serverless, 2 vCores maximum, auto-pause after 60 minutes),
  Azure Database for PostgreSQL flexible server (`Standard_D2ds_v5`, PostgreSQL 16, Query Store,
  `pg_stat_statements`, `hypopg`) with database `checkout`, and Cosmos DB for NoSQL (`orders` and
  `orders_tuned`, 400 RU/s each, free tier when no other account in the subscription uses it).
- Microsoft Entra only, no passwords or keys. The organizer group from `bootcamp-settings.json` is the
  SQL and PostgreSQL Entra administrator and a Cosmos DB data contributor.
- Every participant: Reader on this resource group only, and Cosmos DB Built-in Data Reader.
- PostgreSQL ends **stopped** unless you had started it before a rerun.
- Dashboard entries for every participant: `Lab 05 resource group`, `Lab 05 SQL server`,
  `Lab 05 SQL database`, `Lab 05 PostgreSQL host`, `Lab 05 PostgreSQL database`,
  `Lab 05 Cosmos DB endpoint` and `Lab 05 Cosmos DB database`.

Set `lab05.enabled` to `false` to deploy no Lab 05 environment.

### Per subscription (`shared-deploy-lab.ps1`)

Registers `Microsoft.Fabric`, `Microsoft.DocumentDB` and `Microsoft.CognitiveServices` once and logs
each preferred region's Fabric capacity-unit quota against the labs in the subscription. It reports
problems as warnings: each participant hook re-checks and fails only its own lab.

## Access model

| Principal | Scope | Access |
| --- | --- | --- |
| Participant | Own Fabric workspace | Contributor |
| Participant | Own resource group | Azure **Reader** (read-only: lets `az login` find the subscription and shows the capacity state) |
| Participant | Own Lab 06 accounts | Cosmos DB Built-in Data Contributor on database `cosmosbc`; Cognitive Services OpenAI User on the Foundry account |
| Participant | Lab 05 resource group | Azure Reader; Cosmos DB Built-in Data Reader; SQL and PostgreSQL role `lab_participant` (read-only, granted by `setup_lab.py`) |
| Console service principal | Event subscriptions | Owner (platform guarantee); sole capacity administrator and workspace Admin |
| Organizer group | Lab 05 databases | SQL and PostgreSQL Entra administrator, Cosmos DB data contributor |
| Organizers | Event subscriptions | Contributor (or the capacity suspend/resume and PostgreSQL start/stop actions) to run the lifecycle script |

Participants never receive Owner or Contributor in Azure and are never capacity administrators, so
they cannot pause, resume, resize or reassign their capacity or change any other resource in the
portal. The console grants every participant Owner on their resource group and Reader on the
subscription before `deploy-lab.ps1` runs. Every hook then checks each participant's effective roles
across the event subscription, including roles held through Entra groups and roles inherited from
management groups, against the table above. It removes the participant's direct assignments that are
not in the table, anywhere in the subscription (including the console's Owner and subscription
Reader and any role on another participant's group), and verifies the result. A role it cannot
remove, because it comes through a group or from above the subscription, fails the hook before any
credential is published: remove it at its source and rerun. Don't add organizer accounts as lab
users, because the hooks would remove their direct roles in the event subscriptions. Read-only
visibility stays within the participant's own group and the shared Lab 05 group; subscription Reader
would show every other participant's resources and is not granted.
`Invoke-BootcampLifecycle.ps1 -Action Status` repeats the check without changing anything, for
example after the console reruns or recreates scopes.

## Operator configuration

Before importing the content pack:

1. **Lab 05 organizers.** Create (or choose) an Entra security group of organizers and set its object
   ID and display name in `bootcamp-settings.json` (`lab05.organizerGroupObjectId`,
   `lab05.organizerGroupDisplayName`). PostgreSQL uses the display name as the role organizers sign in
   with. Without it the global hook fails before any Azure call; set `lab05.enabled` to `false` to run
   the bootcamp without Lab 05.
2. **Lab 05 client networks.** `lab05.clientIpRanges` lists the IPv4 addresses or CIDR ranges that may
   reach the Lab 05 databases. The default `"*"` accepts every public IPv4 address, which self-guided
   participants working from anywhere need; Microsoft Entra sign-in and read-only roles still apply.
   Replace it with your venue and organizer ranges if everyone works from known networks.
3. **Session schedule.** Fill in the session table in the repository's root `Readme.md`: one row per
   lab with its date and a time range in CET (UTC+1), for example `12:45–13:45 CET`. The repository
   ships without dates.
4. **Regions and density.** `preferredLocation` is `swedencentral, northeurope, westeurope`: all three
   offer F2 and Database Hub performance monitoring. `labsPerSubscription` is 5 (see quota below).

Commit the changes and import or re-import the content pack from the repository's `main` branch.
Content imported from any repository other than `microsoft/MicroHack` is labelled `Testing`.

## Schedule in the console

Use the console's lab lifecycle wizard to deploy one lab per participant a few days before the first
session, and to keep the environments until the last session ends. The wizard forecasts cost from
`lab-defaults.json` (see [Cost](#cost-and-pausing)). Participant access to the dashboard, and the
deletion of participant scopes when the event ends, are console features: confirm their dates and
behavior in the console before the event. This repository does not enforce access dates; it controls
only what is deployed and its paused or active state.

The console then runs `global-event-deploy.ps1`, `shared-deploy-lab.ps1` per subscription and
`deploy-lab.ps1` per participant. When it finishes, every capacity is paused and PostgreSQL is
stopped. Deploy no more than seven days before the Lab 05 session, or run `Pause` again: Azure starts
a stopped PostgreSQL server automatically after seven days.

## Lifecycle runbook

Run the lifecycle script from a clone of this repository with PowerShell 7.2 or later and Az.Accounts,
signed in (`Connect-AzAccount`) as an organizer. Pass every event subscription; the script only
touches resources the hooks tagged `bootcamp=agentic-data-bootcamp`, never creates, resizes or
deletes anything, and skips resources already in the requested state.

```powershell
$subs = '<event subscription 1>', '<event subscription 2>'
./labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Status -SubscriptionId $subs
./labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Activate -SubscriptionId $subs
./labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Pause -SubscriptionId $subs
```

Add `-Scope Fabric` or `-Scope Lab05` to act on one part, `-EventName '<event>'` when a subscription
holds several events, and `-WhatIf` to preview.

| When | What | Command |
| --- | --- | --- |
| A few days before the first session | Deploy from the console | Lab lifecycle wizard |
| After the deployment | Check states and participant access | `-Action Status` |
| After the deployment (once) | Load and grant the Lab 05 data | [Lab 05 preparation](#lab-05-preparation) |
| 15–30 minutes before a session of Lab 02, 03 or 04 | Resume the participants' capacities | `-Action Activate -Scope Fabric` |
| 60–90 minutes before the Lab 05 session | Start PostgreSQL, then the workload | `-Action Activate -Scope Lab05`, then `labs/05-db-ai-engineering/scripts/lab-power.ps1 -Action Start` |
| After each session | Pause everything | `labs/05-db-ai-engineering/scripts/lab-power.ps1 -Action Stop` (Lab 05), then `-Action Pause` |
| After the event | Clean up | [Cleanup](#cleanup-after-the-event) |

Labs 01 and 06 need no activation. Labs are self-guided: participants can work through any lab at
any time, but labs on a paused capacity or a stopped server only run while you keep them active.
Tell participants which lab to focus on in each session.

## Lab 05 preparation

Do this once after the console deployment, from a clone of this repository on a machine with
PowerShell 7, the Azure CLI, Python 3.11 or later and the Microsoft ODBC Driver 18 for SQL Server,
signed in to the Azure CLI as a member of the organizer group:

```powershell
cd labs/05-db-ai-engineering
python -m venv .venv; .venv/Scripts/python -m pip install -r workload/requirements.txt   # macOS/Linux: .venv/bin/python
az login --tenant <tenant-id>
./scripts/use-console-environment.ps1 -SubscriptionId <subscription of the Lab 05 resource group>
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Activate -Scope Lab05 -SubscriptionId <same subscription>
.venv/Scripts/python scripts/setup_lab.py --participants-from-azure
.venv/Scripts/python scripts/smoke_test.py
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Pause -Scope Lab05 -SubscriptionId <same subscription>
```

`use-console-environment.ps1` writes the organizer settings (`.env.lab`) from the deployed resources.
`setup_lab.py --participants-from-azure` loads the data, enables Database Hub monitoring and grants
read-only SQL and PostgreSQL access to every participant who holds the hook's Reader assignment on
the Lab 05 resource group. Rerun it after adding participants. The lab's
[facilitator guide](../labs/05-db-ai-engineering/docs/facilitator-guide.md) covers the event day, the
workload and troubleshooting.

## Prerequisites

### Fabric tenant settings

A Fabric administrator sets these in the admin portal's tenant settings. Changes can take up to
15 minutes to apply.

| Setting | Enable for | Needed by |
| --- | --- | --- |
| **Service principals can call Fabric public APIs** | A security group that contains the console service principal | `deploy-lab.ps1`: capacities, workspaces, role assignments |
| **Service principals can create workspaces, connections, and deployment pipelines** | The same group | `deploy-lab.ps1`: `POST /v1/workspaces` |
| **Create workspaces**, if your tenant restricts it | The same group | `deploy-lab.ps1` |
| **Users can create Fabric items** | Lab users | Labs 02 and 03 |
| **Users can access data stored in OneLake with apps external to Fabric** | Lab users | Lab 03 uploads its CSV files through the OneLake APIs |
| **Users can use Copilot and other features powered by Azure OpenAI** (plus cross-geo processing if the capacity region has no Azure OpenAI) | Lab users | Lab 02 data agent and Prep data for AI; Lab 03 optional Project Osmos |
| **Semantic Model Execute Queries REST API**, **Users can use the Power BI Model Context Protocol server endpoints (preview)** | Lab users | Lab 02 validation and data questions; Lab 03 optional semantic model |
| **Users can access the Database hub (preview)** | Lab users | Lab 05 |

### Licenses and seats

- `groups: ["M365-E5-Users"]` assigns Microsoft 365 E5, which includes Power BI Pro. Semantic models and
  reports on a capacity smaller than F64 need Pro (Labs 02 and 03); the lakehouse, notebooks and
  pipelines need only the free Fabric license. The console adds the license surcharge to its forecast.
- **GitHub Copilot seats are arranged separately.** `groups` deliberately has no `GHCPUsers` entry.
  Labs 01, 02, 03, 05 and 06 use GitHub Copilot. Participants sign in to Copilot with the GitHub account
  that holds their seat and use the lab account for Azure and Fabric. AI credits are provided.
- Microsoft 365 Copilot (optional step in Lab 02) is not part of E5 and is not provisioned.

### Azure subscriptions and quota

- The console's service principal is Owner of each subscription (platform guarantee).
- **Fabric capacity units**: an F2 uses 2 CU. With `labsPerSubscription: 5` each subscription needs
  10 CU in the region where its labs land. The shared hook logs the limit; request an increase before
  the event. The ARM error code Fabric returns when the quota is exhausted has not been observed, so a
  quota failure might fail a lab instead of moving it to the next region.
- **Models**: per participant, 10 capacity units of `gpt-5.4-mini` and of `text-embedding-3-small`
  (GlobalStandard). Check access and quota with
  `az cognitiveservices usage list --location <region> --subscription <id>`.
- **Lab 05** (global subscription only): 2 Standard Ddsv5 vCores for PostgreSQL and 2 serverless Gen5
  vCores for SQL.
- Default per-region limits on Cosmos DB and Foundry accounts per subscription are well above 5.

### Network and policy

The Lab 05 and Lab 06 resources request public network access and carry the tag
`SecurityControl=Ignore`, which some managed MicroHack tenants honor to keep public endpoints open.
Azure Policy that forces `publicNetworkAccess = Disabled` on Azure SQL, PostgreSQL or Cosmos DB blocks
those labs; request an exemption or use other subscriptions. Data access stays Entra only.

## Cost and pausing

| Resource | Running | Paused or stopped |
| --- | --- | --- |
| Fabric F2 (per participant) | $0.19 per CU-hour in Sweden Central and North Europe, $0.22 in West Europe: **$9.12 per day** | No capacity charge. OneLake storage of the workspace items is still billed. Nothing runs and Fabric does not resume it by itself. |
| Lab 06 Cosmos DB serverless (per participant) | Request units used plus storage | Cannot pause; idle cost is storage only |
| Lab 06 Foundry deployments (per participant) | Tokens used | No idle charge |
| Lab 05 PostgreSQL, Standard_D2ds_v5 | $5.09 per day | Storage and backups, about $0.15 per day. **Azure starts it again after 7 days stopped.** |
| Lab 05 Azure SQL Database serverless | About $0.57 per vCore-hour actually used | Pauses itself after 60 minutes without connections; storage about $0.03 per day |
| Lab 05 Cosmos DB, 2 × 400 RU/s | $0 with the free tier, otherwise $1.54 per day | Cannot pause |

Retail list prices in USD (Azure retail prices API, November 2026). Pausing is not free: storage
keeps billing, a stopped PostgreSQL server restarts after seven days, and Cosmos DB never pauses.

`lab-defaults.json` forecasts the worst case, with everything running all day:

- `estimatedDailyCostsUsd` = **9.62** per participant: the F2 ($9.12) plus a $0.50 allowance for
  Lab 06 requests and tokens.
- `estimatedGlobalDeploymentDailyCostsUsd` = **7** for the event: PostgreSQL running ($5.09), Cosmos DB
  without the free tier ($1.54) and light SQL use. A value above 5 is also what makes the console run
  the global hook.
- `estimatedSharedDeploymentDailyCostsUsd` = 0: the shared hook creates nothing.

Days on which everything stays paused cost a small fraction of the forecast.

## Cleanup after the event

- **Participant resource groups** (capacities and Lab 06 accounts): the console deletes participant
  scopes when the event ends. Foundry accounts are soft-deleted; purge them if you need the names.
- **The Lab 05 resource group** is not a participant scope: the global hook creates it in the event's
  lowest-GUID subscription. Delete it yourself if the console does not:
  `az group delete --name rg-agentic-data-lab05-<hash> --subscription <subscription>`.
- **Fabric workspaces are not Azure resources and remain.** Deleting a capacity soft-deletes the items
  in its workspaces. A Fabric administrator opens **Govern > Workspaces**, filters on `agentic-data-`
  (the description names each workspace's event and participant), gives themselves the Admin role and
  deletes each workspace, or the console service principal, which is Admin of every lab workspace,
  calls `DELETE https://api.fabric.microsoft.com/v1/workspaces/<workspace ID>`. Deleted workspaces stay
  restorable for the tenant's retention period (seven days by default).

## Local testing

The offline tests need PowerShell 7 and Pester 5 or later:

```powershell
Invoke-Pester ./tests
```

They run the hooks and the lifecycle script against an in-memory stand-in for the Azure Resource
Manager and Fabric APIs (`tests/provisioning/FakeCloud.ps1`): the console contract, participant access,
isolation between participants, pause after provisioning, rerun idempotence and lifecycle actions.
`az bicep build --file labautomation/participant.bicep` and `labautomation/lab05-shared.bicep` check the
templates. For a live test, use the [`adminpwsh`](https://github.com/qxsch/adminpwsh) container as the
MicroHack README describes, sign in yourself, set `$env:MHH_EVENTID`, and pass **another** test user's
object ID as the participant: the hook refuses a participant that is also the deploying identity.

## Limitations and open items

- Nothing here has been deployed live. Run a pilot event: tenant settings, quota, licenses, model
  availability and the console's own RBAC behavior have not been proven together.
- If the console re-grants participant roles after the hooks run, participants regain access until the
  next rerun. `-Action Status` reports any participant holding more than Reader.
- Lab 05: Database Hub's SQL performance page documents subscription-level Reader, which is not granted
  (it would expose other participants' resources). The lab falls back to Azure Monitor metrics.
- Lab 02: the presenter's Rayfin app demo needs Fabric App items (preview) and an F8 or larger demo
  capacity, and publishing the data agent needs Microsoft 365 Copilot licenses. Neither is provisioned;
  both steps are optional in the self-guided lab.
- Lab 03: optional Challenge 5 (Project Osmos) needs a second workspace on its own capacity, which is
  not provisioned.
- Lab 04 is a placeholder that uses only the participant's F2 and workspace.
