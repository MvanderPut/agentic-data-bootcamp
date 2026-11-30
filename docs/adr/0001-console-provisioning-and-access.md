# ADR 0001: Console provisioning, least privilege and paused compute

## Status

Accepted, November 2026. The Lab 05 administration and preparation, the organizer configuration and
the organizers' tools are superseded by [ADR 0002](0002-lab05-prepared-by-the-console-identity.md).

## Context

The bootcamp combines five lab repositories into one MicroHack content pack. The console deploys a
few days before the first session, participants must reach the environment without coaches, and
organizers want no compute cost until a session starts. The console grants every participant Owner
on their resource group and Reader on the subscription before the hooks run; several participants
share a subscription.

## Decision

- **One content pack.** Lab 00 is the console deployment (`labautomation/`); Labs 01-06 are folders
  under `labs/` with one console page each, so participants keep one set of credentials.
- **Per participant, one F2 and one Fabric workspace**, never shared. Labs 02-04 share the workspace;
  Lab 03's "empty workspace" rule became "no Lab 03 items".
- **Least privilege enforced by the hooks.** `deploy-lab.ps1` replaces the console's Owner and
  subscription Reader with Reader on the participant's own resource group, keeps resource-scoped
  data-plane roles, removes the participant's other direct roles anywhere in the subscription, and
  fails before publishing credentials if a role remains that it cannot remove (held through a group
  or inherited from above the subscription). The deploying
  identity is the only capacity administrator. Reader keeps `az login` working and shows the capacity
  state; subscription Reader is never granted because it would expose other participants' resources.
- **Lab 05 is one shared environment per event**, deployed by `global-event-deploy.ps1` with an
  organizer group as database administrator, because the lab is designed around one workload that
  everyone investigates. Organizers load data and grant database roles with the lab's own scripts:
  the console runner has no SQL or PostgreSQL client.
- **Pause after provisioning, preserve activation.** Hooks leave new or paused capacities paused and
  PostgreSQL stopped, and leave running compute running, so a rerun never undoes an organizer's
  activation. Organizers activate and pause with `organizer/Invoke-BootcampLifecycle.ps1`, which only
  acts on tagged, existing resources.
- **Lab 06 uses `gpt-5.4-mini`** through the v1 API, because the source's `gpt-4.1-mini` is Deprecated
  and no longer offered to new customers.

## Consequences

- Organizers configure the organizer group and Lab 05 client ranges before importing, and run the
  lifecycle script around sessions. Labs on paused compute only run while organizers keep it active.
- Database Hub's SQL performance view, which documents subscription Reader, falls back to Azure
  Monitor metrics.
- If the console re-grants roles after the hooks, participants regain access until the next rerun;
  `Invoke-BootcampLifecycle.ps1 -Action Status` reports it.
- PostgreSQL restarts by itself after seven days stopped, and storage, OneLake and Cosmos DB keep
  billing while compute is paused.
