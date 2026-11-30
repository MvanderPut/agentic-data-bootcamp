# Microsoft Learn: native dbt contracts and coverage

Reviewed **2026-11-30**. This reference summarizes the relevant native Fabric
guidance in the sources below; it is not a copy of every screenshot or a claim
that every documented feature was live-tested. Recheck the linked sources for
changes. Use [api-first-lakehouse.md](api-first-lakehouse.md) for observed service
differences and the bounded Lakehouse execution evidence.

Read the relevant sections before adapter/authentication changes, source
selection, pipeline orchestration, deployment, full-log analysis or cost advice.
Research and inspection do not authorize any Fabric writes or additional runs.

## Definition contract

The [definition article](https://learn.microsoft.com/en-us/rest/api/fabric/articles/item-management/definitions/dbtjob-definition)
describes `dbtjob-content.json` as required and `.platform` as optional.
Observed items also use `dbt-content.json` and expose `Code/dbt/...` parts.
Discover the actual content path, preserve unknown fields and resubmit all
existing parts using [definition-workflow.md](definition-workflow.md).

The content has three objects: `project`, `profile` and `command`.
The following requirements describe the article, not a validator that should
rewrite a working saved definition.

| Field | Documented type / required | Meaning |
|---|---|---|
| `project.projectType` | String / yes | `OneLake` or `Lakehouse`; project storage, not the transformation adapter. |
| `project.folderPath` | String / no | Project folder location; retain its source-specific meaning. |
| `project.connectionSettings` | Object / yes in the article | Connection to the project location, distinct from the target profile. |
| `profile.profileType` | String / yes | Target adapter/profile; the article does not enumerate every supported profile string. |
| `profile.schema` | String / no in REST | Target schema; the configuration UI asks for a schema. |
| `profile.database` | String / no | Target database where applicable; retain it when switching or updating external adapters. |
| `profile.connectionSettings` | Object / no | In-platform connection settings, depending on profile type. |
| `profile.externalReferences` | Object / no | External connection binding, depending on profile type. |
| `profile.externalReferences.connection` | GUID string / yes when using this binding | Authorized Fabric connection ID, never its credentials. |
| `command.operation` | String / yes | `run`, `build`, `show`, `seed`, `compile`, `test`, `snapshot`. |
| `command.arguments` | Object / no | Optional execution options below. |

| `command.arguments` field | Documented type | Meaning |
|---|---|---|
| `select` | String | Model inclusion; the REST article describes comma-separated names. |
| `exclude` | String | Model exclusion; the REST article describes comma-separated names. |
| `fullRefresh` | Boolean | Rebuild behavior; request explicit approval for data-rebuilding changes. |
| `failFast` | Boolean | Stop after a resource failure. |
| `threads` | Integer | dbt concurrency, not Spark cluster size. |
| `selectorName` | String | Named selector; see the pipeline precedence rule below. |

All six argument fields are optional. Preserve Boolean/integer types instead
of serializing every setting as a string. Do not invent a `vars`, `docs`,
GitHub or Azure DevOps enum/payload merely because another interface supports
a similar feature.

The article's `DbtJobConnectionSettings` has required `type` (String) and
`properties` (object). Its flat `properties` contains required `workspaceId`
and `artifactId` GUID strings, plus optional `rootFolder` and `endpoint`
strings. Its examples use `DataWarehouse` with in-platform settings and
`PostgreSql` with `externalReferences.connection`.

**Compatibility exceptions matter:** the article's own OneLake example uses
only `connectionSettings.type`, while the observed in-item OneLake profile
omitted project connection settings. Observed native target connections used
nested `properties.typeProperties` and `endPoint`, not the article's flat
`endpoint` shape. Keep documented and observed shapes separate. Do not add
missing fields or rename casing blindly to satisfy the table above.

The [item-management support matrix](https://learn.microsoft.com/en-us/rest/api/fabric/articles/item-management/item-management-overview#item-types-api-support)
currently supports generic `DataBuildToolJob` creation both without and with a
payload/definition, plus get/update/delete/list and service principals.
`creationPayload` and `definition` are alternative creation routes, not fields
to combine. An earlier `InvalidDefinitionFormat` failure does not prove that
the generic route is unsupported. Empty dedicated creation followed by
approved configuration remains a useful conservative workflow.

## Permissions and authentication are separate boundaries

The [overview](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview#required-permissions-and-access)
requires Contributor or higher for creation/management, target Warehouse
read/write access, and the stated build/read/write access to linked datasets
and connections. Check the actual target and connection permissions; workspace
access alone is insufficient.

The [dedicated execute endpoint](https://learn.microsoft.com/en-us/rest/api/fabric/databuildtooljob/background-jobs/run-on-demand-execute)
separately documents Member or higher, delegated scope `Item.Execute.All`, and
support for users, service principals and managed identities. Its `202`
response is an accepted run, not successful transformations: poll the returned
job-instance `Location`, wait at least `Retry-After`, and inspect actual output.
For 429, honor `Retry-After`; preserve `requestId`, `errorCode` and details such
as `MissingMinimalPermissions`, `InvalidJobType`, `TooManyRequestsForJobs` or
`ItemNotFound` when diagnosing failures. Do not retry a POST with an alternate
job type after an ambiguous response.

Keep these authentication decisions distinct:

- The caller/orchestrator that invokes the native job.
- The project-source connection that reads repository code.
- The target adapter connection that executes SQL.

Support for SPN on the execute API or pipeline connection does not prove that
every adapter accepts the same authentication kind.

## Managed runtime and target-adapter matrix

The [overview runtime matrix](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview#supported-adapters-and-runtime)
lists these versions; all rows use managed dbt runtime **1.0**, dbt Core
**1.11**, and Python **3.12**. Authentication kinds come from
[configuration guidance](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-configure#adapter-authentication).

| Target | Managed package | Version | Documented target authentication |
|---|---|---|---|
| Fabric Warehouse | `dbt-fabric` | 1.10.0 | Microsoft Entra OAuth |
| Fabric Lakehouse | `dbt-fabricspark` | 1.12.2 | Microsoft Entra OAuth |
| Azure SQL Database | `dbt-sqlserver` | 1.9.1 | Basic or service principal |
| PostgreSQL | `dbt-postgres` | 1.10.0 | Basic |
| Snowflake | `dbt-snowflake` | 1.11.5 | Snowflake authentication |

Do not install or upgrade a local adapter to alter a managed native runtime.
Inspect actual logs for patch-level versions and distinguish the Spark runtime
from the dbt runtime. The overview says native dbt is GA; the execute REST
article still carries a Preview note. Report that documentation discrepancy
without inventing a universal preview-only tenant prerequisite.

When applying a profile, verify adapter, connection and schema, then **Apply**.
Changing adapters requires revalidating dependent fields, SQL dialect,
materializations and packages. Review **Seed data** before connecting: initial
setup can load CSVs and is not necessarily a read-only configuration step.
Use **Advanced Settings > General** for threads/fail-fast/full-refresh and
**Run settings** for node selections; save/apply the intended settings.

## Project source and import limits

| Source | Supported setup and constraints |
|---|---|
| In-item / import | The overview limits imported projects to 5,000 files. Exclude credentials/generated output and verify the project root. For larger projects, use the documented GitHub route or split deliberately. |
| GitHub | Use **Connect to a GitHub project**, a repository URL, saved connection, classic PAT and selected branch. `dbt_project.yml` must be at repository root; subfolder projects are not currently supported on this route. |
| Azure DevOps | Use **Connect to a Git project > Azure DevOps - Source control**. Authenticate with an organizational account or service principal. Select branch and the folder containing `dbt_project.yml`; an empty folder selects the repository root. Subfolders and multiple projects per repository are supported. |

For either repository source, Fabric pulls the chosen branch on each run;
edit models/tests in the repository, not the Fabric file editor. Repository
execution is not the same operation as Fabric workspace Git synchronization.
Do not keep a competing uploaded in-item project as the assumed source.

For Azure DevOps, change **Branch**/**Folder path** in **Advanced settings >
General** and rotate credentials under **Manage connections and gateways**.
The profile step's **Seed data?** option is selected by default in the
documented walkthrough: clear it when seeding is not approved.
Scheduled execution still needs valid source and target credentials.
Do not apply GitHub's classic-PAT/root-only restrictions to Azure DevOps.
Keep secrets in authorized connections, not definitions or committed files.

There is **no cross-run build caching** in runtime 1.0: Fabric compiles and
executes fresh from source, and earlier run artifacts are not available for
recompilation. This is not a claim that SQL engines lack all caching or that
incremental target tables disappear. Do not assume previous `target/` state is
automatically available for a state/defer workflow.

## Pipeline activity, selectors and scheduling

Use native scheduling for independent recurrence; use a pipeline for upstream
ingestion, success/failure/completion paths, validation and notifications.
The documented dbt job activity supports OAuth, SPN and managed/workload
identity for its **DataBuildTool Job** connection. Configure its connection,
workspace and dbt item; validate permissions and the actual resulting run.
This does not replace the target adapter's authentication rules above.

The activity documents `build`, `run`, `compile`, `snapshot` and `test` as its
Option choices. Do not assume its command menu equals the REST enum or that
every UI command is an API operation. The activity maps its remaining settings
to `select`, `exclude`, `fullRefresh`, `failFast`, `threads` and `selectorName`.
All Settings-tab fields support dynamic content. Its documented default thread
count is four, not a recommendation to use four for a small Lakehouse lab.

**`selectorName` names a selector in `selectors.yml` and overrides `select`
and `exclude` in the documented pipeline activity.** Show the effective
selection before execution; do not promise that simultaneous fields combine.
Use pipeline parameters/dynamic content for runtime choices; do not add
undocumented fields to the native execute POST.

Pipeline JSON authoring belongs to `pipeline-migration`; retain the native dbt
job as the transformation item. Airflow is another explicitly chosen
orchestrator, not a native dbt prerequisite. Keep duplicate native/pipeline/
Airflow schedules off when one orchestrator owns recurrence.

For the standalone schedule, review repeat/interval, start date/time, optional
end date/time and time zone before saving. Saving enables the documented
schedule. Inspect the saved state and a real run rather than treating a
configured schedule as proven execution.

## Variable Library and deployment

The [CI/CD walkthrough](https://learn.microsoft.com/en-us/fabric/data-factory/simplify-cicd-for-dbt-jobs)
demonstrates the **Warehouse adapter**, not verified universal support for
every Lakehouse field. Available variable-enabled fields differ by adapter.

1. Establish the initial development target connection first. Then use
   **Adapter settings > Edit connection** to assign Variable Library references.
2. The demonstrated String variables are `workspaceID`, `artifactID` and
   `sqlEndpoint`, bound to workspace ID, Warehouse ID and SQL connection string.
   The example requires the same **connection name and schema name** across
   environments; these two fields are not variable-enabled.
3. Create default/development, Test and Production value sets. Deploy the dbt
   job **and** Variable Library together, then select and verify the intended
   active value set in each destination before a run.
4. All value sets deploy, but only one is active per workspace. A newly
   deployed library starts with its default value set. Later deployments do
   not overwrite the destination's active-set selection.
5. When a pipeline and its referenced dbt item deploy together, the dbt
   activity's relative reference resolves to the corresponding target item.
   Do not replace that with hardcoded workspace/item IDs without a reason.
   The target adapter separately resolves its environment-specific values.

Inspect saved variable/relative references before editing: a literal
connection ID is not equivalent to a Variable Library expression. Do not turn
expressions into copied development IDs or invent their REST serialization.
Use `variable-library-cli` and `deployment-pipelines-authoring-cli` for the
owning operations, with explicit deployment/run approval and target readback.

## Full logs, docs and troubleshooting evidence

The [OneLake logging guide](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-onelake-logs)
describes downloading **Output** as `dbt-output-<run_id>.json` and using
`detailed_monitoring_output_path` to locate full OneLake results.
Use returned metadata or authorized directory discovery; never guess one
universal item/run path. The earlier 1-MB download restriction does not describe
the complete OneLake logs.

Lineage/output-table **rendering** has a documented **10-MB** limit. An empty
or truncated visualization does not establish that the logs or models are
missing. Retrieve full results and preserve the run ID; don't truncate logs
silently or start another transformation just to recover the previous output.

Use `run_results.json` for actual resource status/timing and `manifest.json`
for dependencies, compiled metadata and resolved relations where available.
Compare run-instance wall time with dbt elapsed time; keep startup and retries
visible. Fix compilation/authentication/SQL/test/orchestration errors at their
actual boundary and inspect persisted business results separately.

The how-to documents UI **`dbt docs generate`** output: `index.html`,
`manifest.json` and `catalog.json` under that run's OneLake `target` folder.
Fabric currently stores but does not render this documentation. Use authorized
downloads and an approved documentation viewer. Do not invent a REST
`operation: docs`; the definition enum does not include it.

## Pricing and capacity

The [pricing article](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-pricing)
lists **Data transformation - dbt job**, rate **2 CU hours**, reported per
**DbtItem**, and bases consumption on job-run duration in hours. It includes
compilation, execution/orchestration and dependency handling, not only time
spent returning rows. Do not present the rate as a flat two-CU-hour charge for
every run or as proof that all underlying Warehouse/Spark work is free.

Obtain actual consumption from the Fabric Capacity Metrics app, with capacity
administrator access where needed. Convert measured CU-seconds to CU-hours
with `CU-seconds / 3600`, then apply the relevant regional capacity unit price.
Separate the dbt meter, target-engine compute, Spark startup/idle, and any
orchestration workload when assessing the whole workflow. Avoid double-counting
metrics, and do not infer billed totals from row counts, thread count or the
sample's successful-run duration. Published rates can change.

## Architecture and samples

The patterns article distinguishes Warehouse-only, Lakehouse landing with
Warehouse transformations, Lakehouse refinement with Warehouse Gold, and
Lakehouse-only Spark/Delta. Logical staging/intermediate/marts are not automatic
physical Bronze/Silver/Gold boundaries. Select the execution adapter first,
avoid duplicating transformation logic and verify schema behavior.

For Warehouse reads through a Lakehouse SQL analytics endpoint, three-part
T-SQL access is scoped to the same workspace; documented cross-workspace
patterns use OneLake shortcuts. That read-only endpoint does not accept dbt
Lakehouse writes. Layer transitions need explicit data/type/ownership contracts.

The official **Jaffle Shop** sample walkthrough creates a Warehouse and
preselects schema `jaffle_shop` and seed loading. It is not the workshop's tiny
sales dataset and is not an unchanged Lakehouse tutorial. Obtain approval for
its initial seeding and any created resources; cleanup only explicitly
identified, owned disposable items after approval.

## Reviewed source map

These are coverage pointers, not claims of live verification. Existing native
Lakehouse run evidence remains in the API-first reference. This documentation
refresh did not run Azure DevOps, deployment, pipeline, pricing or new dbt jobs.

| Microsoft Learn source | Skill coverage |
|---|---|
| [DataBuildToolJob definition](https://learn.microsoft.com/en-us/rest/api/fabric/articles/item-management/definitions/dbtjob-definition) | Every documented content field, type, optional/required flag, command and both connection patterns above; full-part workflow and observed-shape exceptions. |
| [dbt overview](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview) | GA/access, all five managed adapters, runtime versions and all five listed limitations above. |
| [Configure](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-configure) | Authentication matrix, adapter/schema/seed setup, Apply, General and Run settings above. |
| [Create, schedule and monitor](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-how-to) | Commands, native schedule, monitoring, docs artifacts; see also project-patterns.md. |
| [GitHub execution](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-run-github) | Repository/branch/classic PAT, root-only project, pull-per-run and no in-Fabric editing. |
| [Azure DevOps execution](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-run-azure-devops) | Entra/SPN, branch/subfolder, initial seeding, credential rotation and repository-only editing. |
| [Pipeline activity](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-activity) | Orchestration auth, command surface, dynamic content, selector precedence and relative deployment references. |
| [Variable Library CI/CD](https://learn.microsoft.com/en-us/fabric/data-factory/simplify-cicd-for-dbt-jobs) | Bindings, unchanged name/schema, active-set lifecycle and paired deployment scope. |
| [Complete OneLake logs](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-onelake-logs) | Output JSON, detailed path field, complete logs and 10-MB rendering limit. |
| [Pricing](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-pricing) | Rate/meter/granularity, duration, changing rates and actual Metrics-based accounting. |
| [Common patterns](https://learn.microsoft.com/en-us/fabric/data-factory/common-dbt-job-patterns) | Four storage/engine patterns, orchestrator choice, same-workspace SQL/shortcuts and no build caching. |
| [Sample tutorial](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-sample-tutorial) | Jaffle Shop Warehouse/seed setup, actual output checks and bounded approved cleanup. |
| [Dedicated execute](https://learn.microsoft.com/en-us/rest/api/fabric/databuildtooljob/background-jobs/run-on-demand-execute) | Role/scope/identities, accepted-run polling, errors and Retry-After; bounded executable example in consumption skill. |
| [Item management](https://learn.microsoft.com/en-us/rest/api/fabric/articles/item-management/item-management-overview) | Documented generic CRUD/create-with-definition support; no universal prohibition based on an older failed payload. |
