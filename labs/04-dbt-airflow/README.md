# Lab 04: Sales pipeline with dbt and Airflow

> **In the Agentic Data Bootcamp** this is Lab 04. Lab 00 already gave you your own **Fabric
> workspace** on your own **F2 capacity** (see your lab dashboard), where you are a **Contributor**.
> Labs 02 and 03 use the same workspace: this lab creates only its own items (`sales_lakehouse`,
> `load_sales_lakehouse`, `sales_dbt_job`, `sales_dbt_airflow` and the optional `Sales` model) and
> leaves theirs alone. Work on it while your organizers have your capacity active.

**From an empty Fabric workspace to a tested sales data pipeline, with GitHub
Copilot as your engineering partner.** You will create a Lakehouse, load a small
sales dataset, build and test your transformations with native Lakehouse dbt,
and validate the results. You create the resources yourself:
only a Fabric capacity and workspace are provided. Building a semantic model
is an optional extension. The next step is to schedule the jobs with Airflow.

**Before you build:** inspect the Fabric skills available in Copilot. Do they
cover native **dbt**, the **Lakehouse adapter**, and **Airflow**? If a capability
is missing, should you create your own skill or use **Microsoft Learn MCP**?
Explain your choice before executing anything.

## Work in a GitHub Codespace (recommended)

A codespace of the bootcamp repository has GitHub Copilot CLI, the Azure CLI
and the Fabric CLI preinstalled:

1. On the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp),
   select **Code** > **Codespaces** > **Create codespace on main** and wait
   until the setup finishes.
2. Select **File** > **Open Folder…**, enter
   `/workspaces/agentic-data-bootcamp/labs/04-dbt-airflow/` and select **OK**.
3. Open a terminal (**Terminal** > **New Terminal**) and sign in with the lab
   account from your dashboard:

   ```bash
   az login --use-device-code
   fab auth login --azure-cli
   ```

   Open https://microsoft.com/devicelogin in a private browser window, enter
   the code and sign in with the lab account; `fab auth login --azure-cli`
   reuses that sign-in.
4. Register this lab's skills and start Copilot in the same terminal:
   `copilot skill add ./skills`, then `copilot` (see [skills/README.md](skills/README.md)).

To import a file from this folder into Fabric, right-click it in the
**Explorer** and select **Download…**. Without a codespace, work from the lab
folder in the extracted Student ZIP.

## Participant lab steps

**Starting point:** you have an existing Fabric capacity and workspace.
You perform the setup below; nobody pre-creates your items.
As workspace **Contributor** you can create and run every item in this lab:
the Lakehouse, the notebook, the dbt Job and the Airflow Job. Run the jobs
from the Fabric portal: Microsoft documents Contributor or higher for creating
and managing dbt Jobs, but Member or higher for the dbt-specific execute REST
API. The original lab's two settings that need the workspace **Admin** role
are taken care of: you keep the workspace's default **starter pool** (step 1
explains why an F2 needs no custom pool), and Lab 00 created the **workspace
identity**, with the Contributor role, for step 9. The core lab does not
require workspace identity or an Airflow connection.

| Step | Participant action |
|---|---|
| 1 | Create a **schema-enabled** Lakehouse named `sales_lakehouse`. Keep the workspace's default **starter pool** for Spark: on an F2 it has one Medium node, 8 Spark vCores, the same compute as the small custom pool this lab uses on bigger capacities (`SalesLabSmall`: two 4-vCore Small nodes, one driver plus one executor). Don't create a custom pool or change the workspace's default pool: that needs the workspace Admin role, and Labs 02 and 03 share this workspace. |
| 2 | Take [notebooks/load_sales_lakehouse.ipynb](notebooks/load_sales_lakehouse.ipynb) from this lab folder ([download](https://raw.githubusercontent.com/Natethebuilder/agentic-data-bootcamp/main/labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb)), import it as a Fabric notebook, attach `sales_lakehouse` as the **default Lakehouse**, and run all cells once. Its first executable cell limits Spark to one driver and one executor (4 vCores / 28 GB each). It creates and loads `seed.customers`, `seed.products` and `seed.orders`. |
| 3 | Confirm the notebook's full-row checks: **5 customers, 5 products, 10 orders**, and total revenue **6423.00**. Existing conflicting/duplicate data makes the notebook stop before inserting sample rows; reruns use insert-only MERGEs rather than duplicate inserts or overwrites. Stop the notebook session after the load finishes, before starting dbt, to avoid overlapping Spark sessions. |
| 4 | **Wait for the Lakehouse SQL analytics endpoint to finish provisioning** before configuring the profile. Confirm that its endpoint is available, not null; for REST, inspect `properties.sqlEndpointProperties.connectionString` on the Lakehouse. Create a native dbt Job named `sales_dbt_job`. In **dbt configurations → change adapter**, select **Fabric Lakehouse**, select `sales_lakehouse`, and set **Schema = `dbo`**. Apply the profile. The Lakehouse adapter is **`dbt-fabricspark` 1.12.2** in Fabric-managed dbt runtime **1.0** (dbt Core **1.11**, Python **3.12**), per the [current Microsoft runtime matrix](https://learn.microsoft.com/fabric/data-factory/dbt-job-overview#supported-adapters-and-runtime). Do not install or upgrade a local adapter for this native job. |
| 5 | Take [fabric-dbt-hol-project.zip](fabric-dbt-hol-project.zip) from this lab folder ([download](https://github.com/Natethebuilder/agentic-data-bootcamp/raw/main/labs/04-dbt-airflow/fabric-dbt-hol-project.zip)) and import it into the native Job. This ZIP is **adapted for Lakehouse**: source catalog from `target.lakehouse`, Spark-compatible models, and Delta table materializations for staging and marts. `dbt_project.yml` is at ZIP root; the editable project is also in this lab folder. Inspect its three sources, six models and six tests with Copilot. Set **Advanced Settings → Threads = 1**, **Fail fast = On**, **Full refresh = Off**; leave native scheduling disabled. |
| 6 | Execute a full native dbt **Build** and inspect actual model/test results, compiled SQL and lineage. Wait for completion; a submitted run is not proof of success. |
| 7 | Open `sales_lakehouse`, switch from **Lakehouse** to **SQL analytics endpoint** using the top-right dropdown, and select **New SQL query**. Paste and run [sql/verify_marts.sql](sql/verify_marts.sql). These are **read-only T-SQL** queries; no notebook or extra Spark session is needed. If the new tables are not visible yet, allow automatic metadata sync to complete and refresh the table list. This starter uses the saved target schema **`dbo`**: `dbo.stg_orders`, `dbo.dim_customer`, `dbo.dim_product` and `dbo.fct_sales`. The `staging`/`marts` folders organize models, not physical schemas. Trace order **1002** from source to fact: quantity **1**, unit price **1200.00**, sales amount **1200.00**. Expected overall sales are **6423.00** across **10 orders**. |
| 8 — Optional | Follow the [Direct Lake runbook](#step-8-direct-lake-runbook-optional): create the model, verify source mappings and owner permissions, refresh it, then check DAX results. Creating model metadata alone does not complete this step. |
| 9 — Optional | Follow the [Airflow runbook](#step-9-airflow-runbook): attach a workspace-identity connection, review the complete one-shot DAG, observe one **scheduled** native Build, then pause the DAG and confirm the environment is **Stopped**. Creation may automatically start compute. |

Step 9 schedules the existing native Job; it does not install local dbt or
reload the sample data. The single Airflow run starts **one additional dbt
Build**, on the same starter pool as your manual Build. `@once` demonstrates
the scheduler without repeated runs. A recurring cron schedule needs an active
scheduler; a stopped Starter pool is not an unattended production scheduler.
The optional semantic model and Airflow extension are outside the core lab's
time target. The latest rehearsal completed steps 1–7; model refresh and
end-to-end Airflow scheduling remain unverified. See [rehearsal evidence](#time-and-compute).
That rehearsal ran on a trial capacity; none of the steps has been run on an
F2 yet. Step 9 in particular is heavy for an F2: see the
[runbook](#step-9-airflow-runbook) before you start it.

### Step 8: Direct Lake runbook (optional)

1. In `sales_lakehouse`, create a semantic model named `Sales` using the
   **physical Delta tables** `dbo.dim_customer`, `dbo.dim_product` and
   `dbo.fct_sales`, not staging views. For this runbook, retain those table
   names and their source column names in the model. Select the intended
   workspace/Lakehouse and verify the source schema is `dbo`.
2. Check both the model owner's and querying user's source access.
   Workspace Contributor or higher provides OneLake Read/ReadAll; otherwise
   obtain the appropriate item permissions or OneLake security access.
   Check **Sales > Settings > Gateway and cloud connections** for the selected
   source and identity. Do not assume that a successful SQL query proves the
   model owner can read the tables through OneLake.
3. If using `semantic-model-authoring` and modeling MCP instead of the portal,
   distinguish **Direct Lake on OneLake** (`AzureStorage.DataLake`) from
   **Direct Lake on SQL** (`Sql.Database`). For OneLake, use the Lakehouse
   item-root URL, `https://onelake.dfs.fabric.microsoft.com/<workspace-id>/<lakehouse-id>`,
   not a guessed `/Tables` URL. Map each entity partition to its physical
   table name and `schemaName="dbo"`. See Microsoft's
   [Direct Lake development guidance](https://learn.microsoft.com/fabric/fundamentals/direct-lake-develop).
4. Create active **one-to-many**, single-direction relationships from
   `dim_customer[customer_id]` to `fct_sales[customer_id]` and
   `dim_product[product_id]` to `fct_sales[product_id]`.
   Add `Total Sales = SUM('fct_sales'[sales_amount])` and
   `Order Count = COUNTROWS('fct_sales')`.
5. Refresh/frame the model, then run this DAX query using an authorized DAX
   execution tool, or inspect both measures in a report:

   ```dax
   EVALUATE
   ROW("Total Sales", [Total Sales], "Order Count", [Order Count])
   ```

   Expect **6423.00** and **10**. Check customer and product breakdowns against
   `sql/verify_marts.sql`, not just the grand total.

**Refresh failure:** if Fabric reports that source tables do not exist or
access was denied, verify physical table/schema mappings, model ownership and
the owner's OneLake source permissions before retrying. Do not recreate the
tables or silently switch to Import mode. The DBTTest rehearsal reached this
error; its exact cause was not established. Consult the
[Direct Lake security guidance](https://learn.microsoft.com/fabric/fundamentals/direct-lake-security-integration).
Model deployment, relationship creation and refresh are separate acceptance
checks; this workshop has not yet demonstrated a successful model refresh.

### Step 9: Airflow runbook

1. Agree a startup/runtime budget before creating compute. Create a Fabric
   **Apache Airflow Job** named `sales_dbt_airflow` using an
   [Airflow Starter pool](https://learn.microsoft.com/fabric/data-factory/apache-airflow-compute),
   not an always-on custom pool. **Check its state immediately after creation:**
   in the rehearsal, creation automatically started the environment. If still
   preparing, stop your own environment and wait for **Stopped**.
   The observed StarterPool reported **Small, five nodes,
   OneHourInactivity**. These are observations, not guaranteed defaults or a
   CU estimate; inspect your environment rather than assuming a short auto-pause.
   **On your F2:** Microsoft bills an Airflow starter pool at the Large size,
   **10 CUs** for as long as it runs
   ([pricing](https://learn.microsoft.com/fabric/data-factory/pricing-apache-airflow-job)),
   five times your F2's 2 CUs, and recommends at least an F8 even for the
   smallest custom pool. Run nothing else on your capacity meanwhile, keep the
   environment running only for the scheduled Build, and stop it as soon as
   the run finishes. If your organizers ask you to skip step 9, do.
2. Your workspace identity already exists: creating one needs the workspace
   Admin role, so Lab 00 created it and gave it the **Contributor** role in
   your workspace, the least the Airflow job needs to run your dbt Job. You
   can see it under **Workspace settings → Workspace identity**. Create the
   Fabric **dbt Job** connection using **Workspace identity** and enable
   **Allow Code-First Artifacts** at creation; a workspace Contributor may
   configure the workspace identity in a connection. Follow the
   [workspace identity connection instructions](https://learn.microsoft.com/fabric/data-factory/apache-airflow-jobs-workspace-identity),
   skipping its steps that enable the identity and grant it a role.
   If the identity is missing or the connection is refused, ask your
   organizers: they rerun the deployment or check the tenant settings.
   Do not change workspace or tenant settings as a workaround.
3. In the Airflow item's **Connections** list, use **+** to add the connection.
   Enable **Fabric Connections** in the item's settings and keep Git sync
   disabled for this route. Record the connection **GUID**, not its display
   name. Creating a workspace connection is **not** attaching it to Airflow.
   No working documented public attachment API was established in the rehearsal;
   use the portal for this step rather than inventing a private endpoint.
4. Create `dags/schedule_sales_dbt.py` with the complete template below.
   Replace all three GUID placeholders and the UTC start date with your lab
   values; the start date must be in the past before unpausing.
   Alternatively, use **Run Fabric Artifact** in the DAG editor to select
   `sales_dbt_job`, then align its scheduling and safety settings with the
   template. Check the **deployed** provider version and generated operator
   arguments. The published provider 0.1.1 documents `DataBuildToolJob`/`DBT`;
   a portal-generated `DBTItems` value belongs to its own provider/runtime
   contract. Do not substitute values or submit fallback runs blindly.

```python
from datetime import datetime, timedelta, timezone

from airflow import DAG
from airflow.providers.microsoft.fabric.operators.run_item import MSFabricRunJobOperator

with DAG(
    dag_id="schedule_sales_dbt",
    schedule="@once",
    start_date=datetime(2026, 1, 1, tzinfo=timezone.utc),
    catchup=False,
    max_active_runs=1,
    is_paused_upon_creation=True,
    dagrun_timeout=timedelta(minutes=30),
    default_args={"retries": 0},
) as dag:
    run_dbt_build = MSFabricRunJobOperator(
        task_id="run_dbt_build",
        fabric_conn_id="<fabric-connection-guid>",
        workspace_id="<workspace-guid>",
        item_id="<existing-dbt-job-guid>",
        job_type="DataBuildToolJob",
        wait_for_termination=True,
        deferrable=False,
        timeout=1500,
        check_interval=30,
        retries=0,
    )
```

5. Keep native dbt scheduling disabled. Start the Airflow environment, verify
   the DAG imports without errors, and explicitly check it is **paused**;
   `is_paused_upon_creation` does not reset an existing DAG's pause state.
   Confirm the existing native Job still has **Build**, Threads=1, Fail fast
   on and Full refresh off. Record its current run count.
6. Unpause the DAG and observe **one scheduled `@once` run**. Do not also click
   **Trigger DAG**. An already-used `@once` DAG will not schedule a new run
   merely by unpausing; inspect run history instead of forcing an extra Build.
   Require a successful Airflow task **and** a linked native dbt run that
   completed with six model successes and six passing tests. Record both run
   IDs, the scheduled run type, timestamps and exactly one additional Build.
   A saved DAG, HTTP 202 or manual native Build is not scheduling evidence.
7. After the run reaches a terminal state, pause the DAG, stop only your
   lab's Airflow environment, and verify **Stopped**. On a timeout/failure,
   inspect whether the linked native dbt run is still active; an Airflow
   timeout alone is not proof that remote compute stopped. Do not stop a
   shared capacity or abandon an active remote run.

This template follows the published operator interface but has **not** been
imported or executed in the deployed Fabric Airflow runtime during the rehearsal.
Connection attachment, DAG import and the scheduled run remain readiness gates.
This DAG runs dbt only; it does not refresh the optional semantic model.

## Downloads and uploads

Every file this lab needs is in this lab folder: `labs/04-dbt-airflow` in the
bootcamp's Student ZIP and in your codespace (right-click a file in the
**Explorer** and select **Download…** to save it for an upload). Working from
GitHub instead? Use the download links
below rather than saving the HTML preview.
If the notebook opens as JSON in your browser, use **Save as** and keep the
filename **`load_sales_lakehouse.ipynb`** (not `.txt` or `.html`). Alternatively,
open its [GitHub file page](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb)
and select **Download raw file**.

| File or folder | Where it goes |
|---|---|
| [load_sales_lakehouse.ipynb](notebooks/load_sales_lakehouse.ipynb) ([download](https://raw.githubusercontent.com/Natethebuilder/agentic-data-bootcamp/main/labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb)) | Import into your Fabric workspace as a **Notebook**; attach `sales_lakehouse` before running. |
| [fabric-dbt-hol-project.zip](fabric-dbt-hol-project.zip) ([download](https://github.com/Natethebuilder/agentic-data-bootcamp/raw/main/labs/04-dbt-airflow/fabric-dbt-hol-project.zip)) | Import into the **native dbt Job**, not the Lakehouse file browser. Keep the ZIP intact; its nine project files have `dbt_project.yml` at ZIP root. |
| [verify_marts.sql](sql/verify_marts.sql) | Paste into **New SQL query** in `sales_lakehouse`'s **SQL analytics endpoint** and run it. This is read-only **T-SQL**, with `TOP (20)` rather than Spark's `LIMIT`; do not add `%%sql`. |
| [skills/](skills/README.md) | Review/register both **complete skill directories** in your Copilot client. Do not upload these to Fabric or import them into the dbt ZIP. |

## Skills or Microsoft Learn MCP?

Inspect the skills' descriptions and instructions rather than assuming a
skill exists or that its name proves it supports this workflow.
This lab folder includes reviewed copies of
[dbt-authoring-cli](skills/dbt-authoring-cli/SKILL.md) and
[dbt-consumption-cli](skills/dbt-consumption-cli/SKILL.md), their companion
references and license. These files are **not automatically installed or
loaded**. Follow [skills/README.md](skills/README.md) for Copilot CLI registration.

The [API-versus-browser audit](skills/dbt-authoring-cli/references/api-first-lakehouse.md)
distinguishes observed behavior from API possibilities.
The [Microsoft Learn coverage reference](skills/dbt-authoring-cli/references/microsoft-learn-reference.md)
maps 14 reviewed pages to instructions, including the complete definition
contract, adapter/authentication matrix, Azure DevOps, pipeline activity,
Variable Library CI/CD, OneLake logs and pricing.
The [refresh policy](skills/dbt-authoring-cli/references/refresh-and-validation.md)
requires periodic source checks and updates when relevant new information is
found; it does not silently install updates or start compute.

- **Current product guidance:** use Microsoft Learn MCP to search/fetch official
  documentation. You do not need to author a skill just to research the lab.
  If Learn MCP is unavailable, use Microsoft Learn in your browser.
- **Reusable team instructions:** optionally create a small repository-local
  skill after researching and reviewing the workflow. Include prerequisites,
  safety checks and evidence requirements; skill authoring is not a prerequisite.

A skill supplies guidance; Microsoft Learn MCP supplies documentation.
Neither grants permissions nor automatically provides a Fabric execution tool.
Check your client's tools, or perform the documented portal actions yourself.
Do not install local dbt or external Airflow as a shortcut.

**Rehearsal result: the two dbt skills alone did not cover steps 1–9.**
`spark-cli` handled workspace/Spark/notebook setup, `sqldw-cli` guided SQL
verification, and `semantic-model-authoring` plus modeling MCP handled model
metadata. Fabric REST/CLI and official documentation supplied additional
execution/research surfaces. The registered SQL endpoint MCP returned
resource-not-found; an already installed, authorized ODBC client executed the
read-only SQL checks instead. The portal SQL query editor in step 7 remains
the participant fallback; do not install packages or bypass authentication.
Airflow connection attachment and scheduler control were not completed.
These are session-specific tool limitations, not proof that the product
cannot support automation.

Ask Copilot:

```text
Inspect the Fabric skills and MCP tools available in this client.
Which explicitly support native Fabric dbt Jobs, the Fabric Lakehouse
adapter and Apache Airflow Jobs? Distinguish guidance from execution tools.
For gaps, use Microsoft Learn MCP, if available, to research current official
documentation. Should we reuse a skill, write a reusable skill, or just use
Learn MCP for this exercise? Explain the trade-off before taking action.
Do not create resources, install packages or change tenant settings yet.
Keep Airflow stopped until step 9 and confirm the test budget before starting it.
```

## Time and compute

**On the bootcamp's F2.** The evidence below comes from a trial capacity. Your
F2 has 2 capacity units, 4 Spark vCores, and its starter pool is one Medium
node, so run one Spark workload at a time: stop the notebook session before
the dbt Job (step 3), and don't run Lab 02 or Lab 03 notebooks at the same
time. A custom pool would not make the lab smaller on an F2, and switching the
workspace's default pool to one would slow every Spark session start in it,
including Labs 02 and 03, by about three minutes.

The SQL, notebook and ZIP are **Lakehouse adaptations**, not Warehouse scripts
that participants must convert. Staging and marts are physical Delta tables;
the Lakehouse SQL analytics endpoint remains read-only for table data.
The load notebook contains its Spark SQL table definitions and sample data;
`sql/verify_marts.sql` verifies the results through the SQL analytics endpoint
with T-SQL. This avoids starting another Spark session for verification, but
SQL queries still consume capacity.
Spark runtime versions and the managed **dbt** runtime are separate version
numbers. A small Spark pool does not select or upgrade the dbt adapter.

The Lakehouse load and native Build were executed on a trial capacity:
**six successful models, six passing tests**, 5 customers, 5 products and
10 fact rows. Actual source-to-fact values matched, including order 1002;
source and fact revenue were both **6423.00**. OneLake run artifacts and
committed Delta files were read back without starting another Spark session.
An earlier successful load took **3m55s**; its native dbt job took **8m55s**
including startup (dbt's own execution timer: **5m47s**). Failed setup attempts
are not included in those successful-run durations.

The actual log confirmed **dbt Core 1.11.8 / fabricspark 1.12.2**. A non-fatal
adapter `UnexpectedJinjaBlockDeprecation` warning was recorded. The adapter's
environment-aware schema macro did not honor `+schema: gold/staging` as
`dbo_gold/dbo_staging` in this native target; the starter therefore omits those
ineffective settings and the verification SQL uses the observed `dbo` schema.

The **2026-11-30 DBTTest rehearsal** created a fresh workspace on trial
capacity and completed steps 1–7. The full investigation took **26m59.7s**
(13:12:34.983 to 13:39:34.652, UTC+01:00), including setup, documentation
research and troubleshooting of steps 8 and 9:

| Timing boundary | Observed duration / result |
|---|---|
| Load notebook job, including queue/startup | **3m50.8s**, Completed |
| Native dbt job, including startup | **8m21.4s**, Completed |
| dbt's own `run_results.json` timer | **5m06.9s**, six models succeeded and six tests passed |
| Optional Direct Lake model | Created with relationships/measures; refresh blocked by missing-source/access error |
| Airflow | Item, identity, connection and paused DAG saved; no scheduled Build executed; final state **Stopped** |

These are distinct timing boundaries, not values to add together or a claim
that all nine steps finished in 27 minutes. The test read back **one** completed
native Build and **zero** native schedules. Actual CU consumption was not
measured; the automatically started Airflow environment also consumed runtime
before it was stopped.

The target for the **core Lakehouse/dbt lab is 50 minutes**, excluding the optional
semantic model and the Airflow extension in step 9. This single automated
rehearsal is evidence, not a participant timing guarantee. Do not treat
individual successful-run times or the original Warehouse lab's timing as a
promise for this route.

Keep the sample small, review changes before running, avoid duplicate builds
and leave all schedules disabled except during the observed scheduling demo.
Spark startup and Airflow startup/idle consume capacity even for small data.
Stop only your own lab resources, never a shared capacity or another person's
work. Use actual Capacity Metrics if a consumption figure is required; unknown
usage is not zero.

The Small pool is a compute configuration, not an always-on Airflow pool.
`threads=1` limits dbt concurrency, not Spark cluster size. Check the actual
Spark session allocation rather than inferring it from a saved pool setting.
Both tested sessions reported one 4-vCore / 28-GB driver and one executor
of the same size: **8 Spark vCores in total**, not one 4-vCore node.
In the earlier verification the previous workspace default pool was restored
and no Airflow runtime was started. In the DBTTest rehearsal, the dedicated
workspace retained its selected small pool and Airflow did auto-start at
creation before being stopped. No Airflow-scheduled dbt run was executed.

## Remaining readiness checks

Before calling this a proven 50-minute, low-capacity lab, repeat the complete
participant route on an F2 and measure actual CU usage. Confirm that the F2
starter pool runs the notebook and the native Build. For step 8, resolve
the source-access/mapping failure, refresh successfully and verify DAX totals
and breakdowns. For step 9, complete connection attachment, verify the deployed
provider/DAG import, and record one successful scheduled run with its linked
native Build and final stopped environment, and check whether the Airflow
starter pool's 10 CUs fit an F2. Neither the saved artifacts nor
the instructions prove those remaining checks have passed.

## Editing the starter

Edit this lab folder's `dbt_project.yml` / `models/` for the dbt project. The notebook's
Spark SQL definitions and sample data are embedded in
`tools/build_notebook.py`; no separate load SQL files are needed.
Edit `sql/verify_marts.sql` directly for the SQL endpoint checks.
Regenerate the notebook and dbt ZIP using Python's standard library, from this
lab folder:

```powershell
python tools/build_notebook.py
python tools/package_dbt.py
python -m unittest discover -s tests -v
```

Keep local authentication profiles, access tokens, logs and generated dbt output
out of the project ZIP and repository.

The two skill snapshots come from the reviewed local Skills for Fabric
contribution. To refresh them from an intentionally selected checkout:

```powershell
python tools/bundle_skills.py --source <path to a skills-for-fabric checkout>
```

The bundler keeps shared Fabric documentation links pointing to upstream
documentation, rather than shipping broken `../../common/` paths.

## Documentation and attribution

- [Native dbt adapters and runtime](https://learn.microsoft.com/fabric/data-factory/dbt-job-overview#supported-adapters-and-runtime)
- [Lakehouse-only dbt pattern](https://learn.microsoft.com/fabric/data-factory/common-dbt-job-patterns#pattern-4-lakehouse-only-medallion)
- [Configure a native dbt Job](https://learn.microsoft.com/fabric/data-factory/dbt-job-configure)
- [Query a Lakehouse with its SQL analytics endpoint](https://learn.microsoft.com/fabric/data-engineering/lakehouse-sql-analytics-endpoint)
- [Airflow workspace identity](https://learn.microsoft.com/fabric/data-factory/apache-airflow-jobs-workspace-identity)
- [Airflow compute and scheduling trade-offs](https://learn.microsoft.com/fabric/data-factory/apache-airflow-compute)
- [Direct Lake source connections, security and owner permissions](https://learn.microsoft.com/fabric/fundamentals/direct-lake-security-integration)
- [Fabric Airflow provider operator reference](https://pypi.org/project/apache-airflow-providers-microsoft-fabric/0.1.1/)

The SQL folder and starter ZIP originate from
[Microsoft's dbt-fabric-hol](https://github.com/microsoft/dbt-fabric-hol),
revision `ad887d50f57ce9d29b6c74c6eeadac7a5c4041c6`. SQL dialect, ingestion,
source qualification and materializations have been adapted for Lakehouse.
The original copyright is preserved under the included [MIT license](LICENSE).
The adapted skill snapshots retain Skills for Fabric's separate
[MIT license](skills/LICENSE).

Adapted for the Agentic Data Bootcamp from
[WinterBootampDBTAirflow](https://github.com/Natethebuilder/WinterBootampDBTAirflow),
originally [Remc0000/WinterBootampDBTAirflow](https://github.com/Remc0000/WinterBootampDBTAirflow)
by Remco van Dam. The bootcamp keeps the workspace's starter pool instead of the
custom `SalesLabSmall` pool (the notebook no longer names that pool) and creates
the workspace identity in Lab 00, so participants need only the Contributor role.
