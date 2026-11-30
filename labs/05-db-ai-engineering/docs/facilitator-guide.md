# Facilitator guide

In the Agentic Data Bootcamp the MicroHack console prepares this lab completely, with no
configuration (Lab 00, `labautomation/global-event-deploy.ps1`). It deploys the Azure SQL database,
PostgreSQL server and Cosmos DB account, loads the data, turns on monitoring, gives every participant
a read-only login and shows the host names on their dashboard. It also leaves PostgreSQL stopped.
The lab is self-guided: participants follow the [participant guide](participant-guide.md), and
nobody needs to present it. This guide covers the day itself and the optional facilitator steps.

| When | What | How |
|---|---|---|
| Up to 7 days before | Console deployment: databases, data, monitoring and participant logins; PostgreSQL ends stopped | MicroHack console, see the [Lab 00 runbook](../../../labautomation/README.md) |
| 60-90 minutes before the session | Start PostgreSQL | Azure CLI, see [On the day](../../../labautomation/README.md#on-the-day-azure-cli) |
| Optional, before the session | Give yourself database access and start the background workload | sections 2 and 3 |
| After the session | Stop the workload and PostgreSQL | section 3, or the Azure CLI pause commands |

## 1. Prerequisites

### Roles

| Task | Role |
|---|---|
| Start and stop PostgreSQL | **Contributor** on the subscription that holds the Lab 05 resource group |
| Optional facilitator steps: workload, smoke test, live index fix | Database access you give yourself as Contributor (section 2) |
| Turn on Database Hub | **Fabric Administrator** |

The console creates the lab accounts and their passwords, and its own identity administers the
databases; there is no organizer group, participant group, Temporary Access Pass or account script
in this bootcamp.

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
- The databases accept Microsoft Entra sign-ins from any IPv4 address. See [Networking](#6-networking).

### Tools on the organizer machine (optional steps only)

Starting and stopping PostgreSQL needs only the Azure CLI. For the optional steps you also need
PowerShell 7, Python 3.11 or later and the
[Microsoft ODBC Driver 18 for SQL Server](https://learn.microsoft.com/sql/connect/odbc/download-odbc-driver-for-sql-server).

```powershell
git clone https://github.com/Natethebuilder/agentic-data-bootcamp.git
cd agentic-data-bootcamp/labs/05-db-ai-engineering
python -m venv .venv
.venv/Scripts/python -m pip install -r workload/requirements.txt   # macOS/Linux: .venv/bin/python
az login --tenant <tenant-id>
```

## 2. Give yourself database access (optional)

The console's identity is the databases' administrator. For the workload, the smoke test and the
live index fix, make yourself an administrator too, with the Azure CLI as Contributor:

```powershell
./scripts/use-console-environment.ps1 -SubscriptionId <subscription of the Lab 05 resource group> -GrantMeAccess
```

The script finds the resource group tagged `bootcamp-component=lab05-shared` (the dashboard shows it
as **Lab 05 resource group**), selects that subscription as the Azure CLI default and writes the
gitignored `.env.lab`, which every other script reads. With `-GrantMeAccess` it also:

- starts PostgreSQL if it is stopped, and adds you as a PostgreSQL Microsoft Entra administrator.
  PostgreSQL accepts several, so the console keeps its access. Your user name is your account name;
  your Entra token is the password. Every PostgreSQL administrator can create and drop the lab index
  and switch to the participant role;
- makes you the Azure SQL Microsoft Entra administrator. Azure SQL has only one, so this replaces the
  console's identity until the next console deployment run sets it back. Participants keep their
  access either way; after such a run, run the script again for your own access;
- gives you Cosmos DB Built-in Data Contributor.

The equivalent Azure CLI commands, for example to run through GitHub Copilot:

```bash
ME=$(az ad signed-in-user show --query id -o tsv); UPN=$(az ad signed-in-user show --query userPrincipalName -o tsv)
az postgres flexible-server microsoft-entra-admin create -g <rg> -s <postgres server> -u "$UPN" -i "$ME" -t User   # "ad-admin" in older CLI versions
az sql server ad-admin create -g <rg> -s <sql server> -u "$UPN" -i "$ME"
az cosmosdb sql role assignment create -g <rg> -a <cosmos account> --scope / --principal-id "$ME" \
  --role-definition-id 00000000-0000-0000-0000-000000000002
```

New database roles can take a few minutes to take effect. Then check every track:

```powershell
.venv/Scripts/python scripts/smoke_test.py
```

The smoke test runs the participant scripts with participant permissions (`EXECUTE AS` the
`lab_probe` user in SQL, `SET ROLE lab_participant` in PostgreSQL), checks that each fix returns the
same rows, and checks that writes are denied. Every line should read `PASS`. Then sign in as one lab
account and confirm that [Database Hub](https://powerbi.com/workloads/fdh/databaseHub) lists the
three resources. Role assignments and the first monitoring data can take 15 minutes to appear.

Azure restarts a stopped PostgreSQL server after **7 days**, so stop it again if the event is further
away. `./scripts/lab-power.ps1 -Action Status` shows the state of every engine.

## 3. Event day

| When | Action |
|---|---|
| T-90 min | Start PostgreSQL with the Azure CLI. With database access (section 2), `./scripts/lab-power.ps1 -Action Start -WorkloadMinutes 240` instead starts PostgreSQL, wakes Azure SQL, checks every engine and starts the background workload, so the monitoring charts show fresh activity. Its log is in `.lab/workload.log`. |
| T-30 min | If the workload runs: in Database Hub or the portal metrics, confirm that CPU or RU charts show activity for all three resources. |
| During | Optionally apply the agreed PostgreSQL index live with `python scripts/run_sql.py --engine pg --file postgresql/facilitator/10-apply-fix.sql`, then let everyone re-run `01-investigate.sql`. Reset with `postgresql/facilitator/11-reset.sql`. |
| After | `./scripts/lab-power.ps1 -Action Stop` stops the workload and PostgreSQL, or use the Azure CLI pause commands. Azure SQL pauses itself. |
| A participant joined late | Add them in the console and rerun the deployment: it creates their logins and skips everything else. |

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

## 4. Costs

| Engine | Running | Paused |
|---|---|---|
| Azure SQL Database, serverless, 2 vCores max | about $0.57 per vCore-hour of actual use | storage only, about $0.03/day |
| PostgreSQL flexible server, Standard_D2ds_v5 | $5.09/day | storage only, about $0.15/day |
| Cosmos DB, 2 containers × 400 RU/s | $0 with the free tier, otherwise $1.54/day | cannot pause |

Retail list prices in USD (Sweden Central and West Europe, November 2026). The session day costs
roughly $5 to $10. The console deployment loads Cosmos DB at 10,000 RU/s per container for a few
minutes, billed as one hour: about $1.50 per load. Only one Cosmos DB account per subscription can use the free tier, and only when
the account is created: the global hook applies it when no other account in the subscription uses it. Microsoft-internal
subscriptions, which include the MicroHack lab subscriptions, can't use it.
Database Hub and its performance monitoring are free.

## 5. After the event

The Lab 05 resource group is not a participant scope. Delete it when the bootcamp is over, unless the
console removes it with the subscription: `az group delete --name <Lab 05 resource group>`.
`sql/facilitator/99-cleanup.sql` removes only the lab schema from a database you keep.

## 6. Networking

The databases accept Microsoft Entra sign-ins from any IPv4 address: self-guided participants and the
console's runner connect from addresses nobody knows in advance, and every sign-in still needs an
Entra token. No IP list has to be maintained.

- Some corporate and venue networks block outbound database ports (1433 for SQL, 5432 for PostgreSQL).
  Participants on such a network can use another one, such as a phone hotspot.
- **Policies that disable public network access.** Some organizations use Azure Policy to force
  `publicNetworkAccess = Disabled` on Azure SQL and Cosmos DB. Participants
  then can't connect, and the SQL firewall rule fails to deploy. Options: associate both resources
  with a [Network Security Perimeter](https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts)
  (public preview for SQL Database and Cosmos DB), request a policy exemption from your governance
  team, or use a subscription without that policy.

## 7. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| The deployment log says `Lab 05 is deployed, but its data setup did not finish` | The message names the engine and the error. Fix the cause and rerun the deployment; finished steps are skipped and the other labs are unaffected. |
| SQL error 40613 "database is not currently available" | A paused database is resuming. Retry after a minute; the scripts retry automatically. |
| You can no longer sign in to Azure SQL | A console deployment run made the console's identity the SQL administrator again. Run `use-console-environment.ps1 -GrantMeAccess` again. |
| `server closed the connection unexpectedly` (PostgreSQL) | The server is stopped, or your network blocks port 5432. |
| A participant's PostgreSQL or SQL sign-in fails | Their login is created by the console deployment: rerun it if they joined after it ran. |
| Database Hub shows nothing | Check the Lab 05 Reader role, the Fabric licence and the tenant setting, and wait 15 minutes after granting. |
| SQL Performance page is empty | Expected with resource-group Reader: participants use the portal metrics. For your own check, keep the workload running. |
| `Continuous access evaluation ... InteractionRequired` from the Azure CLI | Your sign-in is stale. Run `az login --tenant <tenant-id>` again. |

## 8. What has been tested

These results come from the lab's original repository, where the facilitator deployed the
environment with their own script:

- **PostgreSQL:** deployed in Azure and tested end to end: setup, every participant check in the smoke test, and `lab-power.ps1` start, status and stop.
- **Azure SQL Database:** the template is validated with what-if, and every participant and
  facilitator script was rehearsed on SQL Server 2019 (LocalDB): the baseline reads 990 pages, the
  rewrite reads 15, and both return the same 25 orders. It hasn't yet run in Azure because the test
  subscription blocks public network access.
- **Cosmos DB:** deployed in Azure, but loading data and the query exercises haven't run there yet,
  for the same reason.

The console deployment and its data setup are new in the bootcamp and have not run in Azure yet. Its
PostgreSQL client and setup scripts ran against a local PostgreSQL server; run `scripts/smoke_test.py`
after the first deployment: it covers all three tracks.

## Facilitator-only scripts

| Script | Purpose |
|---|---|
| `scripts/use-console-environment.ps1` | Write `.env.lab` from the console deployment; `-GrantMeAccess` makes you a database administrator |
| `scripts/lab-power.ps1` | Start or stop PostgreSQL together with the background workload, and show every engine's state |
| `scripts/smoke_test.py` | Check every track with participant permissions |
| `scripts/run_sql.py` | Run any lab `.sql` file with Entra sign-in; `--as-participant` uses participant permissions |
| `postgresql/facilitator/10-apply-fix.sql` / `11-reset.sql` | Apply the agreed index live, then reset between cohorts |
| `sql/facilitator/90-workload.sql` | A manual SQL workload, if you can't run the Python workload |
| `sql/facilitator/99-cleanup.sql` | Remove only the lab schema from a database you keep |

The data, monitoring and participant logins come from the bootcamp's
[`labautomation/lab05-data-helpers.ps1`](../../../labautomation/lab05-data-helpers.ps1) and its scripts in
[`labautomation/lab05`](../../../labautomation/lab05).
