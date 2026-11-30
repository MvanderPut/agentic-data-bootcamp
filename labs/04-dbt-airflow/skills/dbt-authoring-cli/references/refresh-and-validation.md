# Keeping the dbt skills current

Review policy added: **2026-11-30**. Source coverage and individual test dates
belong in the relevant references; this date does not revalidate every feature.

## When to check for changes

- While actively maintaining or using these skills, review official sources
  about monthly. Before a new project, check whether the last relevant review
  is older than 30 days.
- Review sooner when new Microsoft Learn information is found, the managed dbt
  runtime or Fabric Airflow provider changes, release notes announce a relevant
  feature, or an API/runtime result contradicts these instructions.
- Recheck the managed runtime matrix before relying on an adapter version.
  Do not substitute PyPI's latest version or GitHub main for Fabric's matrix.

This is a review instruction, not a background timer or automatic self-update.
Do not install an extension, schedule a task, overwrite an installed skill or
modify plugin files without the user's approval.

## Review the authoritative sources

Start with the links and coverage matrix in
[microsoft-learn-reference.md](microsoft-learn-reference.md).
Fetch the current pages, compare the affected sections and record the actual
review date and source URL. Do not claim to have checked a page that could not
be retrieved.

Check the relevant surfaces separately:

1. Managed adapter/Core/Python matrix and adapter authentication support.
2. Item definitions, supported item APIs, the dedicated execute API, required
   roles/scopes, operation enums and long-running-operation contracts.
3. Profile configuration, GitHub/Azure DevOps projects, pipeline activity and
   Variable Library promotion. A documented Warehouse walkthrough is not proof
   of identical Lakehouse support.
4. OneLake logs/artifacts, monitoring limits and pricing. A UI rendering limit
   is not a storage limit; published meter rates are not measured run costs.
5. Airflow operator/authentication/version compatibility only when Airflow is
   in scope. Never start an Airflow runtime just to refresh documentation.

Distinguish a changed contract from an older observation. Preserve useful
observations with their version and limits instead of promoting them to a
universal rule or deleting an inconvenient documented alternative.

## Validate safely and label the evidence

| Evidence | What it establishes | What it does not establish |
|---|---|---|
| Official documentation | The stated product contract at the review date | Successful execution in this tenant/runtime |
| Local mocked or static tests | The exercised helper logic, packaging or syntax | Live API permissions, provider compatibility or Spark execution |
| Live metadata/API inspection | The observed accessible definitions, settings, history or artifacts | A newly executed transformation or every supported adapter |
| Live terminal run plus artifacts | The specific command, models/tests and versions actually observed | Other commands, external targets, deployment promotion or Airflow scheduling |
| Blocked or deferred | Why a particular check was not completed | Proof the feature is unsupported |

Prefer read-only discovery and existing run artifacts first. `getDefinition`
uses POST but is an inspection operation; execute/import/update/delete and
schedules have different side effects. A native `compile` may still start
managed compute: absence of model writes does not mean zero capacity usage.

Before any live execution, confirm the target, writes, run count and compute
budget with the user. Reuse an approved tiny fixture; do not run every supported
operation or adapter merely to fill a checklist. Do not inject a failure by
damaging existing models/data. A failed submission is not permission to retry
with several guessed job types or authentication methods.

If a setting must change, obtain approval, save its current value, change only
the necessary field, read it back and restore it afterwards, including on
failure. Do not change tenant settings, identities or connection permissions
under the guise of a documentation refresh. Stop only owned test resources.
Never bypass package/feed/network protection or disable certificate checks.

Record command, versions, terminal status, model/test outcomes, elapsed-time
basis, cleanup and remaining gaps. Keep tokens, identity/connection details,
live GUIDs, endpoint URLs and raw logs in private evidence, not public skills.
Do not infer CU consumption from elapsed time, row count or a Small pool.

## Publish a reviewed change

1. Update the reviewed source checkout and the affected references, not just
   an installed copy. Add the source/date, the correction and its evidence
   level. Document unresolved discrepancies explicitly.
2. Run the existing focused example/asset tests. Keep skill frontmatter
   compatible with the host; Copilot descriptions must not exceed 1,024
   characters. A mocked pass must remain labelled as mocked.
3. With approval, synchronize the complete skill directories, references and
   license to plugin mirrors, installed directories and published bundles.
   Preserve portable shared-document links; do not install only SKILL.md
   when it depends on companion references.
4. Check resulting file parity and local links. If discovery metadata changed,
   verify discovery/enabled state in the target client. Do not assume a copied
   file was loaded into an already-running session.
5. Publish only the intended repository changes and verify the remote
   revision/files. Do not push another source checkout or update an upstream
   pull request without authorization.
