# Native Lakehouse dbt and Airflow orchestration

## Select the execution engine, not just the project location

| Target | Adapter | SQL dialect | Materialized output |
|---|---|---|---|
| Fabric Warehouse | `dbt-fabric` | T-SQL | Warehouse tables |
| Fabric Lakehouse | `dbt-fabricspark` | Spark SQL via Fabric Livy | Delta tables in OneLake |

`project.projectType` describes where the **project files** live; it does not
select the transformation engine. A project stored in a Lakehouse can still
target a Warehouse. The Lakehouse SQL analytics endpoint is read-only for table
data and cannot execute dbt writes.

Checked against Microsoft Learn on 2026-11-30, the documented managed runtime V1.0 includes dbt Core 1.11,
Python 3.12, `dbt-fabric` 1.10.0 and `dbt-fabricspark` 1.12.2. Consult the
[runtime matrix](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview#supported-adapters-and-runtime)
before pinning assumptions; these are managed-runtime versions, not a request
to install adapters locally.

For a Lakehouse target, select **Fabric Lakehouse** in the dbt job's adapter
settings and choose the target Lakehouse. Retrieve its saved definition using
[definition-workflow.md](definition-workflow.md), preserve the profile and
connection fields, and overlay the project. The observed native Lakehouse
profile is now documented in [api-first-lakehouse.md](api-first-lakehouse.md):
`profileType=Lakehouse`, target schema `dbo`, and nested connection type
`Lakehouse`. It was saved and read back through the public definition API.
This is observed compatibility evidence, not an expansion of the older public
definition article's examples into a universal contract.

For schema-enabled Lakehouses, keep `lakehouse` and `schema` distinct:
`lakehouse: sales_lakehouse`, `schema: dbo`. In adapter 1.12.2, setting both
to the Lakehouse name can select legacy/non-schema naming behavior. Declare a
source's catalog with `database: "{{ target.lakehouse }}"`, `schema: seed`;
inspect its rendered relation instead of promising three-part SQL. The verified
native run rendered sources as `seed.customers` in the bound Lakehouse.

**Adapter-specific schema behavior:** the managed 1.12.2 macro delegates to
`generate_schema_name_for_env`, not dbt's default concatenating macro.
For a non-`prod` target it returns `target.schema`, even when `+schema: gold`
is configured. The tested native run put all six models in `dbo`; it did **not**
create `dbo_gold` or `dbo_staging`. With a `prod` target, the macro can use the
custom schema as-is. Inspect the actual target and manifest. For a minimal
native lab, omit custom schema settings and use the explicitly saved target
schema; folders still organize the project without selecting physical schemas.

## Layered SQL project

Use a project name that matches the key under `models` and `seeds`. Confirm
adapter schema behavior instead of assuming that folder names become schemas.

```yaml
name: analytics_project
version: 1.0.0
config-version: 2
profile: analytics_project
model-paths: ["models"]
seed-paths: ["seeds"]
models:
  analytics_project:
    staging:
      +materialized: table
      +file_format: delta
    marts:
      +materialized: table
      +file_format: delta
```

Use small seeds only for static reference data or demonstrations, not bulk
production ingestion. Use `ref()` between models; add `not_null`, `unique`, and
relationship tests on the relevant keys. Confirm that Spark staging views are
visible on the intended consumption surface; Direct Lake consumes curated
physical Delta tables, not Spark views.

For adapter **1.12.2**, explicitly using `file_format: delta` selects the
Delta replace-table materialization path. Do not copy options such as
`auto_optimize` from a newer GitHub main branch without checking that exact
managed adapter tag. The upstream dbt setup guide describes **self-hosted**
`profiles.yml` and pip installation too; native Fabric jobs do not require
either a local adapter install or credentials in the project ZIP.

## Constrain Spark separately from dbt threads

Start a tiny lab with one 4-vCore / 28-GB driver and one executor of the same
size, dynamic executors 1–1. A custom MemoryOptimized/Small pool must allow
**two nodes** (for example autoscale 1–2). A maximum of one node caused
`SparkSettingsComputeExceedsPoolLimit`: 8 claimed vCores versus a 4-vCore
pool limit. `threads=1` alone cannot fix that error.

Select the pool for the notebook. Change a workspace default only with explicit
approval in a dedicated lab workspace, save its original value, and restore
that field afterwards. Verify actual session details; do not assume native dbt
uses the notebook's `%%configure` cell or that a successful notebook proves
dbt's resource allocation. The tested native dbt session independently reported
4 driver cores / 28 GB, 4 executor cores / 28 GB, one executor and dynamic
allocation maximum one. Stop only owned sessions; never pause a shared
capacity. Spark startup/idle also consume resources; a CU figure requires
Capacity Metrics, not extrapolation from row count.

For seed-loading Spark SQL, alias VALUES columns **inside** a SELECT subquery:

```sql
MERGE INTO seed.example AS target
USING (SELECT * FROM VALUES (1, 'sample')
       AS sample(id, label)) AS source
ON target.id = source.id
WHEN NOT MATCHED THEN INSERT (id, label) VALUES (source.id, source.label);
```

`USING (VALUES ...) AS source(id, label)` failed with
`COLUMN_ALIASES_NOT_ALLOWED` in the tested Spark runtime. Before any inserts,
compare existing rows with the expected sample and reject conflicts/duplicates.
An insert-only MERGE is repeatable but does not repair conflicting existing
values. Never solve a small lab load by dropping existing tables.

## Orchestrate the existing native job

Use the Fabric Airflow provider to trigger the **native dbt job**, not a local
dbt CLI subprocess. Attach an authorized Fabric connection to the Airflow item.
For Fabric-managed connections, use its connection **GUID**, not its display
name; ordinary Airflow UI connection IDs are a different resolution path.
Enable triggers in the Airflow environment before using `deferrable=True`.

```python
from datetime import datetime, timedelta, timezone

from airflow import DAG
from airflow.providers.microsoft.fabric.operators.run_item import MSFabricRunJobOperator

with DAG(
    dag_id="orchestrate_native_dbt",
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
        item_id="<dbt-job-guid>",
        job_type="DataBuildToolJob",
        wait_for_termination=True,
        deferrable=False,
        timeout=1500,
        check_interval=30,
    )
```

The published Fabric provider **0.1.1** documents
`job_type="DataBuildToolJob"` (alias `DBT`) for native dbt jobs;
do not reject it based on the older REST `jobType=Execute` example. These values
are version/surface-specific: inspect the deployed provider and job definition
when troubleshooting a mismatch. Do not silently try multiple run requests,
which can duplicate execution.

Do not treat a portal generator value such as `DBTItems` as interchangeable
with the published provider's values. Inspect the provider installed in the
actual Fabric runtime and obtain a real task/run result before claiming that
the DAG works. In the latest rehearsal, the Airflow item, workspace identity,
code-first connection and paused DAG were persisted, but connection attachment,
DAG import in the running environment and a scheduled Build were not verified.
The [workshop runbook](../../../README.md#step-9-airflow-runbook) lists the
portal steps and acceptance evidence. The template is not an executed example.

Creating the Airflow item **automatically started compute** in that rehearsal.
Check state immediately and stop the owned environment while preparing.
Observed StarterPool settings were Small, five nodes and OneHourInactivity;
inspect actual settings rather than promising a specific auto-pause delay.
`is_paused_upon_creation` does not pause an existing DAG. Before unpausing,
verify pause state and absence of an earlier scheduled `@once` run. Observe
one scheduled run, do not add a manual trigger, and leave native scheduling
disabled. After terminal task and native-job outcomes, pause the DAG and verify
the environment is Stopped. An Airflow timeout does not prove a remote run ended.

Workspace identity guidance additionally requires **Allow Code-First
Artifacts** when creating the Fabric connection (the setting cannot be changed
after creation), the job's **Fabric Connections** toggle, and attaching that
connection to the Airflow item. Current workspace-identity support is not
compatible with Airflow **Git sync** and reserves `AZURE_CLIENT_ID`,
`AZURE_TENANT_ID` and `AZURE_AUTHORITY_HOST`. Check the specific execute
endpoint's role requirements; do not assume a generic Contributor statement
satisfies every endpoint. Do not enable a tenant-wide API setting on behalf of
a participant without administrator approval.

The DAG above runs dbt only. It **does not refresh a semantic model**.
If requested, hand off Direct Lake model creation, framing/refresh, and DAX
verification to `semantic-model-authoring`. Make downstream refresh depend on
successful dbt termination, not just an accepted trigger.

## Verify the actual outputs

Check the dbt job's terminal status, failed/skipped models, and tests; then
validate target row counts, key uniqueness, nulls, orphan foreign keys, and
business aggregates. For a Lakehouse, verify that curated tables are Delta.
For Airflow, confirm the task links to the expected dbt job instance and the DAG
finished successfully. For Direct Lake, separately verify relationships,
measures, framing/refresh and DAX results against the curated tables. Do not
substitute counts from a demonstration or claim live execution from saved logs.

Sources:
- [Common dbt job patterns](https://learn.microsoft.com/en-us/fabric/data-factory/common-dbt-job-patterns)
- [Configure a dbt job](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-configure)
- [Run Fabric items with Airflow](https://learn.microsoft.com/en-us/fabric/data-factory/apache-airflow-jobs-run-fabric-item-job)
- [Fabric Airflow provider: job types and GUID secrets backend](https://pypi.org/project/apache-airflow-providers-microsoft-fabric/)
- [Airflow workspace identity and limitations](https://learn.microsoft.com/en-us/fabric/data-factory/apache-airflow-jobs-workspace-identity)
- [Lakehouse adapter tag v1.12.2](https://github.com/microsoft/dbt-fabricspark/tree/v1.12.2)
- [Self-hosted adapter setup (not a native-job install step)](https://docs.getdbt.com/docs/local/connect-data-platform/fabricspark-setup)
