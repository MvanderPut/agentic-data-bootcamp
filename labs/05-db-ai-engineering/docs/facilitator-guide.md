# Facilitator guide

In the Agentic Data Bootcamp the MicroHack console deploys this lab's shared environment for you
(Lab 00, `labautomation/global-event-deploy.ps1`), creates the lab accounts and shows every
participant the host names on their dashboard. This guide takes the organizers from that deployment
to a running lab and back. Budget about 30 minutes for the one-time preparation and 15 minutes on the
event day. The lab is self-guided: participants follow the [participant guide](participant-guide.md);
nobody needs to present it.

| When | What | Command |
|---|---|---|
| Up to 7 days before | Console deployment (PostgreSQL ends stopped) | MicroHack console, see the [Lab 00 runbook](../../../labautomation/README.md) |
| Once, after the deployment | Organizer settings, data, access, checks, stop | sections 2 and 3 |
| 60-90 minutes before the session | Start PostgreSQL, wake the lab and start the workload | section 4 |
| After the session | Stop the workload and PostgreSQL | section 4 |

## 1. Prerequisites

### Roles

| Task | Role |
|---|---|
| Load data, grant access, run the workload | Member of the **organizer group** set in `labautomation/bootcamp-settings.json` (SQL and PostgreSQL Entra admin, Cosmos DB data contributor) |
| Start and stop PostgreSQL, raise Cosmos DB throughput while seeding | **Contributor** on the subscription that holds the Lab 05 resource group |
| Turn on Database Hub | **Fabric Administrator** |

The console creates the lab accounts and their passwords; there is no separate participant group,
Temporary Access Pass or account script in this bootcamp.

### Tenant settings (once per tenant)

1. **Database Hub:** in the Fabric admin portal, enable **Users can access the Database hub (preview)**
   for everyone or for the lab users.
2. **Fabric Free licences:** participants need a free Fabric licence. Either allow self-service
   sign-up (Entra authorization policy `allowedToSignUpEmailBasedSubscriptions`), so participants get
   it on first sign-in, or assign **Microsoft Fabric (Free)** licences. Lab accounts with the
   bootcamp's Microsoft 365 E5 licence, which includes Power BI Pro, can already sign in to Fabric.

Database Hub itself needs no Fabric capacity and no extra licence.

### Azure

- The global hook deploys into the event's lowest-GUID subscription, in the first preferred region
  that works. All of the bootcamp's preferred regions (Sweden Central, North Europe, West Europe)
  support Database Hub performance monitoring
  ([list](https://learn.microsoft.com/fabric/database/hub/add-sql#regional-availability-and-data-handling)).
- Quota for 2 Standard Ddsv5 vCores (PostgreSQL) and 2 serverless Gen5 vCores (Azure SQL).
- Participants get **Reader on the Lab 05 resource group only**, never on the subscription: other
  participants' resources share that subscription. Database Hub documents subscription Reader for its
  performance views, so the participant guide falls back to Azure Monitor metrics in the portal.
- The databases accept Microsoft Entra sign-ins from `lab05.clientIpRanges` in
  `labautomation/bootcamp-settings.json` (default: every public IPv4 address). See [Networking](#7-networking).

### Tools on the organizer machine

PowerShell 7, Azure CLI 2.60 or later, Python 3.11 or later and the
[Microsoft ODBC Driver 18 for SQL Server](https://learn.microsoft.com/sql/connect/odbc/download-odbc-driver-for-sql-server).

```powershell
git clone https://github.com/Natethebuilder/agentic-data-bootcamp.git
cd agentic-data-bootcamp/labs/05-db-ai-engineering
python -m venv .venv
.venv/Scripts/python -m pip install -r workload/requirements.txt   # macOS/Linux: .venv/bin/python
az login --tenant <tenant-id>
```

## 2. Connect to the console deployment

```powershell
./scripts/use-console-environment.ps1 -SubscriptionId <subscription of the Lab 05 resource group>
```

The script finds the resource group tagged `bootcamp-component=lab05-shared` (the dashboard shows it
as **Lab 05 resource group**), selects that subscription as the Azure CLI default and writes the
gitignored `.env.lab`, which every other script reads. Your PostgreSQL user name is the organizer
group's display name; your Entra token is the password. It changes nothing in Azure.

## 3. Prepare the lab (once)

PostgreSQL is stopped after the deployment. Start it, prepare the data and access, then stop it again:

```powershell
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Activate -Scope Lab05 -SubscriptionId <subscription>
.venv/Scripts/python scripts/setup_lab.py --participants-from-azure
.venv/Scripts/python scripts/smoke_test.py
pwsh ../../labautomation/organizer/Invoke-BootcampLifecycle.ps1 -Action Pause -Scope Lab05 -SubscriptionId <subscription>
```

| Step | What it does |
|---|---|
| `sql` | Loads 300,000 orders, enables Database Hub performance monitoring, creates the read-only role and adds every participant to it |
| `pg` | Loads 2,000,000 payments and creates the read-only `lab_participant` role |
| `pg-users` | Creates a PostgreSQL login for every participant, so they can sign in with their own account name |
| `cosmos` | Loads 100,000 orders into `orders` and `orders_tuned` (briefly raises throughput to 10,000 RU/s) |

`--participants-from-azure` reads the participants from the Reader assignments the console deployment
made on the Lab 05 resource group, then their user names from Microsoft Entra ID. Finished steps are
detected and skipped, so you can re-run the script safely. If participants are added later, rerun the
console deployment, then `setup_lab.py --participants-from-azure --only sql,pg-users`.
(`--participant-group <group>` still works for a plain Entra group of lab accounts.)

The smoke test runs the participant scripts with participant permissions (`EXECUTE AS` the
`lab_probe` user in SQL, `SET ROLE lab_participant` in PostgreSQL), checks that each fix returns the
same rows, and checks that writes are denied. Every line should read `PASS`.

Then sign in as one lab account and confirm that
[Database Hub](https://powerbi.com/workloads/fdh/databaseHub) lists the three resources. Role
assignments and the first monitoring data can take 15 minutes to appear.

Azure restarts a stopped PostgreSQL server after **7 days**, so run the `Pause` command again if the
event is further away. `./scripts/lab-power.ps1 -Action Status` shows the state of every engine.

## 4. Event day

| When | Action |
|---|---|
| T-90 min | `./scripts/lab-power.ps1 -Action Start -WorkloadMinutes 240` starts PostgreSQL, wakes Azure SQL, checks every engine and starts the workload. Its log is in `.lab/workload.log`. |
| T-30 min | In Database Hub or the portal metrics, confirm that CPU or RU charts show activity for all three resources. |
| During | Optionally apply the agreed PostgreSQL index live with `postgresql/facilitator/10-apply-fix.sql`, then let everyone re-run `01-investigate.sql`. Reset with `11-reset.sql`. |
| After | `./scripts/lab-power.ps1 -Action Stop` stops the workload and PostgreSQL. Azure SQL pauses itself. |

Keep the organizer machine awake while the workload runs. On macOS and Linux, keep the terminal open.

### Suggested 60-minute session

| Minutes | Activity |
|---|---|
| 0-10 | Participants read the incident and sign in (participant guide) |
| 10-20 | Monitor: find the resource under pressure in Database Hub or the portal metrics |
| 20-50 | Investigate and optimize: one track (SQL, PostgreSQL or Cosmos DB) |
| 50-60 | Verify: compare evidence before and after |

The [lab walkthrough diagram](lab-walkthrough.png) covers the journey, the architecture, the three
tracks and this runbook on one page.

## 5. Costs

| Engine | Running | Paused |
|---|---|---|
| Azure SQL Database, serverless, 2 vCores max | about $0.57 per vCore-hour of actual use | storage only, about $0.03/day |
| PostgreSQL flexible server, Standard_D2ds_v5 | $5.09/day | storage only, about $0.15/day |
| Cosmos DB, 2 containers × 400 RU/s | $0 with the free tier, otherwise $1.54/day | cannot pause |

Retail list prices in USD (Sweden Central and West Europe, November 2026). The session day costs
roughly $5 to $10. Only one Cosmos DB account per subscription can use the free tier, and only when
the account is created: the global hook applies it when no other account in the subscription uses it.
Database Hub and its performance monitoring are free.

## 6. After the event

The Lab 05 resource group is not a participant scope. Delete it when the bootcamp is over, unless the
console removes it with the subscription: `az group delete --name <Lab 05 resource group>`.
`sql/facilitator/99-cleanup.sql` removes only the lab schema from a database you keep.

## 7. Networking

The databases accept Microsoft Entra sign-ins only from `lab05.clientIpRanges`.

- The default `"*"` lets self-guided participants connect from anywhere. Replace it with the public
  egress ranges of the venue or corporate network, plus remote participants' and organizers' addresses,
  when everyone works from known networks; then re-import the content pack and rerun the deployment.
- Some corporate networks send database traffic from different addresses than web traffic. If
  PostgreSQL reports `server closed the connection unexpectedly`, the client's database egress
  address isn't allowed.
- **Policies that disable public network access.** Some organizations use Azure Policy to force
  `publicNetworkAccess = Disabled` on Azure SQL and Cosmos DB. Participants
  then can't connect, and the SQL firewall rule fails to deploy. Options: associate both resources
  with a [Network Security Perimeter](https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts)
  (public preview for SQL Database and Cosmos DB), request a policy exemption from your governance
  team, or use a subscription without that policy.

## 8. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| SQL error 40613 "database is not currently available" | A paused database is resuming. Retry after a minute; the scripts retry automatically. |
| `server closed the connection unexpectedly` (PostgreSQL) | The client IP isn't in `lab05.clientIpRanges`, or the server is stopped. |
| Cosmos DB 403 that mentions the account firewall | Same as above, for Cosmos DB. |
| `No participant Reader assignments` from `setup_lab.py` | The console deployment has not granted participants yet. Rerun it, then rerun the script. |
| Database Hub shows nothing | Check the Lab 05 Reader role, the Fabric licence and the tenant setting, and wait 15 minutes after granting. |
| SQL Performance page is empty | Expected with resource-group Reader: participants use the portal metrics. For your own check, run `setup_lab.py --only sql` (enables monitoring) and keep the workload running. |
| `Continuous access evaluation ... InteractionRequired` from the Azure CLI | Your sign-in is stale. Run `az login --tenant <tenant-id>` again. |

## 9. What has been tested

These results come from the lab's original repository, where the facilitator deployed the
environment with their own script:

- **PostgreSQL:** deployed in Azure and tested end to end: setup, every participant check in the smoke test, and `lab-power.ps1` start, status and stop.
- **Azure SQL Database:** the template is validated with what-if, and every participant and
  facilitator script was rehearsed on SQL Server 2019 (LocalDB): the baseline reads 990 pages, the
  rewrite reads 15, and both return the same 25 orders. It hasn't yet run in Azure because the test
  subscription blocks public network access.
- **Cosmos DB:** deployed in Azure, but loading data and the query exercises haven't run there yet,
  for the same reason.

The console deployment, the organizer group as administrator and `--participants-from-azure` are
new in the bootcamp and have not run live yet. Run `scripts/smoke_test.py` after every deployment:
it covers all three tracks.

## Facilitator-only scripts

| Script | Purpose |
|---|---|
| `scripts/use-console-environment.ps1` | Write `.env.lab` from the console deployment |
| `scripts/run_sql.py` | Run any lab `.sql` file with Entra sign-in; `--as-participant` uses participant permissions |
| `postgresql/facilitator/10-apply-fix.sql` / `11-reset.sql` | Apply the agreed index live, then reset between cohorts |
| `sql/facilitator/90-workload.sql` | A manual SQL workload, if you can't run the Python workload |
| `sql/facilitator/99-cleanup.sql` | Remove only the lab schema from a database you keep |
