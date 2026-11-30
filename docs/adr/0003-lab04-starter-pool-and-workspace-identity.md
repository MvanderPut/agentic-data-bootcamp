# ADR 0003: Lab 04 on the workspace's starter pool and a console-created workspace identity

## Status

Accepted, November 2026.

## Context

Lab 04 comes from a dbt and Airflow lab rehearsed on a trial capacity by a workspace Admin. It
created a custom Spark pool (`SalesLabSmall`, two Small nodes) and made it the workspace default for
native dbt runs, and it gave a workspace identity the Member role for an Airflow connection. In the
bootcamp, participants are workspace Contributors on their own F2, and Labs 02, 03 and 04 share that
workspace. Custom pools, the default pool and workspace identities need the workspace Admin role;
the console identity is Admin of every lab workspace.

## Decision

- **No custom pool.** On an F2 the starter pool is one Medium node, 8 Spark vCores, the same compute
  as the source's two Small nodes. Making a custom pool the default would slow every Spark session
  start in the shared workspace by about three minutes, Labs 02 and 03 included. The lab keeps the
  starter pool, and its notebook no longer names the custom pool.
- **`deploy-lab.ps1` provisions the workspace identity** and gives it the Contributor role, the
  documented minimum for Airflow jobs. Participants, as Contributors, may use it in a connection.
  A failure only warns, because the Airflow step is optional.
- **Step 9 (Airflow) is optional** and flagged as unverified on an F2.

## Consequences

- Participants need no role above Contributor, and the organizers configure nothing for Lab 04.
- The dbt-specific execute REST API documents Member; the Airflow Fabric provider calls the generic job
  scheduler, which documents no role. If a pilot shows the Airflow run needs Member, granting it to the
  workspace identity would let participants act as Members through their DAGs: a decision for the
  organizers, not a default.
- An Airflow starter pool is billed at 10 CUs while it runs, five times an F2, and the
  tenant setting *Service principals can call Fabric public APIs* must cover the workspace
  identities, which in practice means the entire organization.
