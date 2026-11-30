# ADR 0002: Lab 05 prepared by the console identity, with no operator configuration

## Status

Accepted, November 2026. Supersedes the Lab 05 administration and preparation in ADR 0001.

## Context

The first console deployment failed before any Azure call: the global hook required an organizer
group in `labautomation/bootcamp-settings.json`, and a failed global hook stops every lab of the
event. Organizers want to import the repository, deploy everything a few days ahead, have it paused,
and resume what a session needs with GitHub Copilot and the Azure CLI. Lab 05's source had its
facilitator load data and grant access from a Python script. The console runner has PowerShell 7,
Az PowerShell and the Azure CLI, but no Python, `psql` or `sqlcmd`, and the console's service
principal has no Microsoft Graph permissions.

## Decision

- **No configuration.** `bootcamp-settings.json` is gone. Lab 05 is always deployed, and its endpoints
  accept every IPv4 address, so neither participants nor the runner need an IP list; every data
  plane stays Microsoft Entra only.
- **The console identity administers Lab 05.** It is the Azure SQL Entra administrator (its
  application ID as SID), a PostgreSQL Entra administrator (registered under its application ID) and a
  Cosmos DB data contributor.
- **The global hook prepares Lab 05 completely**: data, monitoring and a read-only login per
  participant, each step skipped once done. Azure SQL uses the `System.Data.SqlClient` that ships with
  PowerShell and `CREATE USER ... WITH SID = ..., TYPE = E`, which needs no Graph lookup. PostgreSQL
  uses a minimal wire-protocol client on .NET sockets (TLS, token as password, simple queries) and
  `pgaadauth_create_principal_with_oid`. Cosmos DB uses its REST API with an Entra token, at
  10,000 RU/s while loading. Nothing is downloaded at run time.
- **A data step that fails is a warning, not a failure**, so it never stops the other labs; a rerun
  finishes it.
- **Organizers act on the day with the Azure CLI**: resume and pause commands in the Lab 00 runbook,
  and, for the optional facilitator steps, administrator access they give themselves as Contributor.
  PostgreSQL accepts several administrators, and its lab tables belong to a role every administrator
  inherits. Azure SQL accepts one, so an organizer replaces the console identity until the next
  console run.

## Consequences

- Importing and deploying needs no preparation; rerunning the deployment adds late participants.
- A Lab 05 data failure leaves that lab incomplete, with a warning in the deployment log, until a
  rerun, instead of failing the whole event.
- The PostgreSQL client supports only what the hook needs and was tested against a local server, not
  yet against Azure.
- Organizers who make themselves the Azure SQL administrator lose that access at the next console run.
