# Reviewed native Fabric dbt skills

| Skill | Purpose |
|---|---|
| [dbt-authoring-cli](dbt-authoring-cli/SKILL.md) | Author/configure native dbt Jobs, projects, profiles and commands; distinguish Lakehouse Spark/Delta from Warehouse execution. |
| [dbt-consumption-cli](dbt-consumption-cli/SKILL.md) | Discover/inspect jobs, definitions, run history, logs and results. Inspection alone does not authorize starting a job. |

Install **both directories together**, including every companion reference.
The consumption skill links to shared references under the authoring skill.
These are reviewed snapshots, not a promise that every documented feature has
been exercised. See the [Learn coverage matrix](dbt-authoring-cli/references/microsoft-learn-reference.md)
and [refresh/validation policy](dbt-authoring-cli/references/refresh-and-validation.md).

## Use with GitHub Copilot CLI

Open a GitHub Codespace of the bootcamp repository (see the
[lab page](../README.md#work-in-a-github-codespace-recommended)), extract the
bootcamp's Student ZIP or clone the bootcamp repository. After
reviewing the files, run this from this lab's folder, `labs/04-dbt-airflow`, in
a terminal:

```powershell
copilot skill add ./skills
copilot skill list
```

Directory registration adds that location to your personal Copilot settings;
keep the extracted checkout at that path. In an existing Copilot session use
`/skills reload`, then check `/skills list`. Verify that the resolved skills
are enabled and point to the intended copy, particularly if another plugin
already supplies the same names.

Do not register only a single raw SKILL.md URL: a single-file install does not
provide this bundle's companion references. The plain `skills/` folder is not
automatically a project skill-discovery location. Other clients have their own
installation/discovery rules; follow the documentation for your client.

Skills do not install Fabric tools, grant permissions or create resources.
Use Microsoft Learn MCP, if available, for current official documentation.
Do not install local dbt or an external Airflow runtime for the native lab.
The [latest rehearsal](../README.md#time-and-compute) completed steps 1–7
using additional Spark/SQL/modeling skills and execution tools; these two dbt
skills alone were not sufficient for the whole workshop. The model was saved
but did not refresh successfully. Airflow resources and a paused DAG were
saved, but connection attachment and a scheduled run were not completed.
Follow the [step 8 runbook](../README.md#step-8-direct-lake-runbook-optional)
and [step 9 runbook](../README.md#step-9-airflow-runbook) for the remaining
portal actions and acceptance checks. Airflow creation auto-started compute
in the rehearsal; verify the environment state immediately.

## Source, refresh and license

These snapshots come from a reviewed Skills for Fabric contribution.
The root [README](../README.md#editing-the-starter) describes how maintainers
regenerate the bundle from an explicitly selected source checkout. Review
sources periodically and when new relevant information is discovered; do
not automatically overwrite installed skills.

Shared Fabric documentation links point to Microsoft's upstream repository.
The complete bundled skills retain the separate [MIT license](LICENSE).
