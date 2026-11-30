# API-first Lakehouse dbt: browser audit and compatibility evidence

Documentation and observed API behavior checked on **2026-11-30**. Distinguish
documented contracts, persisted definitions, successful runs and UI-only
observations. A saved profile is not proof that its transformations succeeded.
No complete browser-free replay of every workshop action is claimed.
For the complete documented field/adapter matrix and additional Learn guidance
on Azure DevOps, pipeline activity, Variable Library, full logs and pricing,
read [microsoft-learn-reference.md](microsoft-learn-reference.md).

## What can replace the browser?

| Browser operation | API / non-browser equivalent | Evidence and boundary |
|---|---|---|
| Locate the workspace, Lakehouse or dbt Job | Paginated workspace/item lists, followed by exact name/type resolution | Used in the lab. Reject missing or ambiguous names. |
| Create a schema-enabled Lakehouse | Create Lakehouse/item with `enableSchemas: true`, then retrieve Lakehouse properties | Used in the lab. Confirm `properties.defaultSchema`; do not infer schema support from its display name. |
| Create an empty native dbt Job | Dedicated `POST /workspaces/{workspaceId}/dataBuildToolJobs`; generic item creation without a definition was also accepted | Generic empty creation was observed. Current item-management docs also support generic create-with-definition; that complete route was not replayed here. |
| Choose Fabric Lakehouse, select the target and enter `dbo` | Read-modify-write the full dbt definition using the observed Lakehouse profile below | Initial selection was done in the UI to discover the real shape. The later DBTTest rehearsal created a fresh job, saved the profile and completed Build through the public APIs. Wait for the Lakehouse SQL endpoint to provision before binding. |
| Set Build, Threads=1, Fail fast | Update `command.operation` / `command.arguments` in the same complete definition | Used and read back. Preserve unrelated profile/project settings and all parts. |
| Import the project ZIP | Unpack the approved project and upload files to the item's `Code/dbt/` via OneLake DFS, or use approved definition parts | Both DFS upload and, in the later rehearsal, complete definition-part upload were used. The nine project files were read back byte-for-byte; the service reformatted content JSON, requiring semantic field comparison. |
| Import, attach and save the load notebook | Notebook create/updateDefinition with `format: ipynb`, dependency metadata and a subsequent `getDefinition?format=ipynb` | Used and read back. The default getDefinition format need not be ipynb; never assume a `.ipynb` part exists without requesting that format. Route notebook execution to `spark-cli`. |
| Choose small Spark compute | Spark custom-pool create/update and workspace Spark settings APIs | Used. Admin permission and explicit approval are required for workspace defaults. A default-pool change affects other workloads. |
| Run and monitor native dbt | Dedicated execute API; poll its returned job-instance Location | Used: Completed. The generic scheduler's `jobType=Execute`, observed response `jobType=DBTItem` and an Airflow provider's `job_type` are different surfaces. |
| Read per-model results, compiled SQL and dependencies | Obtain the actual run's OneLake logs, `run_results.json`, `manifest.json` and compiled files where accessible | Retrieved the actual run artifacts: six successful models and six passing tests. Discover paths rather than inventing a stable layout. The API does not reproduce the rendered lineage diagram. |
| Inspect actual dbt Spark resources | Lakehouse `livySessions` list/detail APIs, correlated by the submitted dbt run ID | Used. The matching `dbtjob_<run-id>` session reported four driver cores, four executor cores, one executor and Spark runtime 2.0; it ended Succeeded. |
| Validate source/mart rows and revenue | Read-only SQL endpoint, or a Delta snapshot reader over authorized OneLake access | Earlier checks used committed Delta snapshots. In the DBTTest rehearsal the registered SQL MCP returned resource-not-found; an installed authorized pyodbc/TDS client executed all six verification queries instead. Both routes confirmed 5 customers, 5 products, 10 fact rows and revenue 6423.00 without another Spark session. The portal SQL editor remains the participant fallback. |
| Diagnose a failed notebook cell | Spark session details, Advisor, documented driver/Livy logs; retained portal item snapshot when needed | In this lab the logs and Advisor did not expose the actionable cell traceback. The portal snapshot did. No public cell-output/snapshot API was established; do not present a guessed/private portal endpoint as supported. |
| Sign in / grant consent | An existing authorized CLI identity can serve API calls | Interactive sign-in, MFA, consent and tenant approval may still require a human. Never script credentials or scrape reusable browser tokens. |
| Start, inspect or schedule Airflow | Airflow item/environment/file APIs and the deployed Airflow API/provider, if documented and authorized | DBTTest item creation auto-started compute; stop and Stopped were verified. A paused DAG was uploaded and read back. Workspace identity and connection creation succeeded, but connection attachment had no established documented public route and the Airflow web API connection failed. No scheduled Build was executed. |
| Create and query a Direct Lake model | `semantic-model-authoring` with modeling MCP, followed by refresh and DAX verification | The model, two relationships and measures were saved. Refresh reported missing source tables or denied owner access; the exact cause was not resolved. Metadata persistence is not successful framing or query evidence. |

This means **most authoring/configuration browser actions have API
equivalents**, not that all visual diagnostics or authentication steps have a
proven public-API substitute.

## Observed native Lakehouse profile

The managed runtime matrix currently documents **dbt-fabricspark 1.12.2**,
dbt runtime **1.0**, dbt Core **1.11** and Python **3.12**. Use
`dbt-fabric` for Warehouse, not for Lakehouse Delta writes. Do not use the
latest PyPI package or GitHub main branch as Fabric's installed-version
evidence. Recheck the matrix and inspect the actual run log.
The successful native run independently reported **dbt Core 1.11.8** and
**fabricspark 1.12.2** in its log; its manifest also recorded Core 1.11.8.

The saved native Lakehouse profile used this structure:

```json
{
  "project": {
    "projectType": "OneLake",
    "folderPath": "dbt"
  },
  "profile": {
    "profileType": "Lakehouse",
    "schema": "dbo",
    "connectionSettings": {
      "name": "<resolved-lakehouse-name>",
      "properties": {
        "type": "Lakehouse",
        "typeProperties": {
          "workspaceId": "<resolved-workspace-id>",
          "artifactId": "<resolved-lakehouse-id>",
          "endPoint": "<resolved-sql-endpoint-fqdn>"
        }
      }
    }
  },
  "command": {
    "operation": "build",
    "arguments": {
      "threads": 1,
      "failFast": true
    }
  }
}
```

`endPoint` is case-sensitive and came from the UI-saved connection. Discover
the corresponding metadata with
`GET /workspaces/{workspaceId}/lakehouses/{lakehouseId}` at
`properties.sqlEndpointProperties.connectionString`. Retaining this endpoint
field does **not** make the SQL endpoint the transformation engine: the
Lakehouse adapter executes Spark SQL through Livy and writes Delta.
New Lakehouses can temporarily return a null endpoint while provisioning.
Wait and re-read their properties; do not save a null endpoint or submit Build
as a provisioning test.

The public definition article still illustrates an older flat connection
shape and the content path `dbtjob-content.json`. The observed service returned
`dbt-content.json`. Require exactly one recognized content part from
getDefinition; preserve its exact name, unknown fields and all existing parts.
Use [definition-workflow.md](definition-workflow.md), not a one-part replacement.

After retrieving the complete definition and resolving the intended
Lakehouse, the following prepares an explicitly approved **new-job** profile.
It is not permission to rebind an existing production job.

```powershell
# $headers, $definition, $content and $contentPart come from definition-workflow.md.
# $WS_ID and $LH_ID must already have been resolved by paginated listing.
$uri = "https://api.fabric.microsoft.com/v1/workspaces/$WS_ID/lakehouses/$LH_ID"
$lakehouse = Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -MaximumRedirection 0
$endpoint = $lakehouse.properties.sqlEndpointProperties.connectionString
if (-not $lakehouse.properties.defaultSchema -or -not $endpoint) {
    throw 'Expected a schema-enabled Lakehouse with a resolved SQL endpoint.'
}
$content.profile = [pscustomobject]@{
    profileType = 'Lakehouse'
    schema = 'dbo'
    connectionSettings = @{
        name = $lakehouse.displayName
        properties = @{
            type = 'Lakehouse'
            typeProperties = @{
                workspaceId = $WS_ID
                artifactId = $LH_ID
                endPoint = $endpoint
            }
        }
    }
}
$content.command.operation = 'build'
$content.command.arguments = [pscustomobject]@{ threads = 1; failFast = $true }
```

For an existing Lakehouse job, edit only the approved fields in its retrieved
profile. Encode the modified content, submit the **complete** definition and
compare the saved profile and project parts before running. A sanitized
example is not a request to paste live identifiers or connection details into
source control.

## Compute and evidence pitfalls

- Inspect the actual adapter's schema macro. Managed 1.12.2 uses
  `generate_schema_name_for_env`: a non-`prod` target kept models in `dbo`
  despite custom `+schema` settings. Do not promise `dbo_gold` by applying
  dbt's default concatenation rule to this adapter. The manifest and compiled
  relations, not YAML configuration alone, establish the output namespace.
- One Small driver plus one Small executor means **8 vCores / 56 GB combined**.
  A one-node Small pool has only 4 vCores / 28 GB and rejected that request
  before Spark started. Allow two nodes while limiting executors to 1–1.
- Notebook `%%configure` does not configure a separate native dbt Job. Inspect
  both actual session allocations independently; record the selected pool,
  driver/executor sizes, executor count and elapsed time.
- Runtime **2.0** in Spark monitoring is a Spark runtime, not a dbt adapter
  version. Native managed dbt runtime **1.0** is a separate version.
- A `200` update/readback proves persistence; `202` means accepted; successful
  transformations/tests require terminal run evidence and per-resource output.
- Reuse a known submitted job's Location after a timeout. Do not POST an
  alternate job type as an automatic retry or start another session merely
  to diagnose the failed one.
- Record failed setup attempts separately from the successful baseline.
  Do not hide startup, retries or troubleshooting in a claimed 50-minute lab
  duration, and do not infer CU consumption from vCores.
- The successful load took about **3m55s**. Native dbt took **8m55s** from its
  job-instance start/end timestamps; its own `run_results.json` elapsed time
  was about **5m47s**. These are different timing boundaries, not conflicting
  measurements. Neither proves the complete participant/Airflow route fits
  50 minutes.
- The later fresh-workspace DBTTest rehearsal took **26m59.7s** overall,
  including setup and research/troubleshooting of incomplete steps 8 and 9.
  Its notebook took **3m50.8s**, native Build **8m21.4s**, and dbt's internal
  timer **5m06.9s**. Steps 1–7 succeeded; Direct Lake refresh and Airflow
  scheduling did not. Do not present this as a completed nine-step timing.
- The run emitted an adapter-macro `UnexpectedJinjaBlockDeprecation` warning;
  its presence did not prevent the twelve successful model/test results.
  Record warnings separately from failed models rather than hiding them.
- Reading arbitrary Parquet files is not a Delta snapshot: respect transaction
  logs, removed files, schema mapping and deletion vectors. If a reader rejects
  a table feature, do not disable it or silently ignore affected rows. Use a
  compatible reader or a supported endpoint. The tested tiny insert-only
  snapshots had no actual deletion-vector descriptors or column mapping.

## Sources

- [Managed adapter/runtime matrix](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-overview#supported-adapters-and-runtime)
- [Native Job configuration](https://learn.microsoft.com/en-us/fabric/data-factory/dbt-job-configure)
- [dbt public definition contract](https://learn.microsoft.com/en-us/rest/api/fabric/articles/item-management/definitions/dbtjob-definition)
- [Dedicated native execute API](https://learn.microsoft.com/en-us/rest/api/fabric/databuildtooljob/background-jobs/run-on-demand-execute)
- [Lakehouse properties](https://learn.microsoft.com/en-us/rest/api/fabric/lakehouse/items/get-lakehouse)
- [Lakehouse Livy session discovery](https://learn.microsoft.com/en-us/rest/api/fabric/lakehouse/livy-sessions/list-livy-sessions)
- [Notebook public APIs](https://learn.microsoft.com/en-us/fabric/data-engineering/notebook-public-api)
- [Custom Spark pool update, including 1–2 Small nodes and one executor](https://learn.microsoft.com/en-us/rest/api/fabric/spark/custom-pools/update-workspace-custom-pool)
- [Workspace Spark settings](https://learn.microsoft.com/en-us/rest/api/fabric/spark/workspace-settings/update-spark-settings)
- [OneLake API access](https://learn.microsoft.com/en-us/fabric/onelake/onelake-access-api)
- [Generic schedules (job-type support must be verified)](https://learn.microsoft.com/en-us/rest/api/fabric/core/job-scheduler/create-item-schedule)

The generic schedule API exists, but this lab did not create a native dbt
schedule. Do not infer the correct job type or successful scheduling from the
generic API example. The workshop deliberately leaves native dbt scheduling
off when Airflow is responsible for recurrence.
