# AGENTS.md

This repository holds the material for the **Agentic Data Bootcamp**: six self-guided labs about data
and AI on Microsoft Fabric, Azure databases and GitHub Copilot, plus Lab 00, which provisions every
participant's environment. It is one content pack for the
[MicroHack](https://github.com/microsoft/MicroHack) console.

**Scope of these instructions.** They are for contributors maintaining this repository. When you
assist a participant inside a lab folder (`labs/*`), follow that lab's own instructions instead
(`.github/copilot-instructions.md` in the lab folder), and never commit or push.

## Workflow

- **Commit and push after every session.** Keep `main` up to date so colleagues always see the latest state. This applies especially during the `/wayfinder` flow: push map/ticket context and any resulting docs before ending a session.
- **Context and docs go straight to `main`.** Files such as `AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, and `docs/agents/` may be committed and pushed directly.
- **Code changes need at least one reviewer.** Any change to bootcamp code (labs, scripts, infrastructure, workflows) goes through a pull request and needs at least one approving review before merging. Do not push code changes directly to `main`.

## Bootcamp conventions

- **Console contract.** `labautomation/` follows the MicroHack lab automation contract: keep the hook
  parameter blocks exactly as documented, use only `lab-defaults.json` keys from the published schema,
  never sign in or switch subscriptions in a hook, and run `Invoke-Pester ./tests` after any change.
- **Least privilege.** Participants get Contributor in their own Fabric workspace, Reader on their own
  resource group (and on the shared Lab 05 group) and resource-scoped data-plane roles. Never grant
  them Owner or Contributor in Azure or capacity administration; the hooks fail if they keep more.
  The hooks remove every other direct role a participant holds in the event subscription, so a new
  participant Azure role must also be added to `Test-LabParticipantAssignmentAllowed` in
  `labautomation/bootcamp-lab-helpers.ps1`.
- **One F2 and one workspace per participant**, never a shared capacity. Labs 02-04 share the
  workspace, so each lab names its own items and leaves the others alone.
- **Paused by default.** Hooks leave capacities paused and PostgreSQL stopped after provisioning;
  organizers activate them with the Azure CLI commands in `labautomation/README.md`.
- **No operator configuration.** Importing the repository must be enough: hooks need no settings
  file, and the console identity administers what they deploy, including the Lab 05 databases and
  their data.
- **Copy rules.** Never state an AI credit amount; say AI credits are provided. `lab-defaults.json`
  requests no `GHCPUsers` group: organizers arrange GitHub Copilot seats separately. Session times
  are ranges with the zone, for example `12:45–13:45 CET`.
- **Self-guided labs.** Lab pages must work without a coach or presenter; organizers only announce
  which lab each session focuses on and run the environment.

## Agent skills

### Issue tracker

Issues live in GitHub Issues for `Natethebuilder/agentic-data-bootcamp`, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
