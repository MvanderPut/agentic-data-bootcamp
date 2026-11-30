# Agentic Data Bootcamp

Six self-guided labs about data and AI on Microsoft Fabric, Azure databases and GitHub Copilot, plus
Lab 00, which provisions every participant's environment through the MicroHack console.

## Language

**Lab**:
One numbered learning unit (Lab 01 to Lab 06), with a console page in `challenges/` and its content
in its own folder under `labs/`. A lab may contain its own challenges, as Labs 03 and 06 do.
_Avoid_: MicroHack (when referring to an individual bootcamp lab)

**Lab 00**:
The organizers' provisioning lab: the console deployment of `labautomation/`, whose only purpose is
to deploy what every participant needs for the whole bootcamp. Participants have nothing to build in it.

**Self-guided lab**:
A lab whose pages are complete without a coach or presenter. Organizers announce which lab each
session focuses on; participants can do the others at their own pace.

**Session**:
A scheduled block, in CET, during which organizers activate the compute a lab needs and participants
focus on that lab. Session times are always ranges with the zone, for example `12:45–13:45 CET`.

**Content pack**:
The unit imported into the MicroHack console, containing participant and coach material and Lab 00.
This repository is one content pack.
_Avoid_: Lab (when referring to the platform import unit)

**Participant environment**:
What Lab 00 gives one participant for the whole bootcamp: an F2 capacity and one Fabric workspace on
it, the Lab 06 Cosmos DB and Foundry accounts, read-only access to the shared Lab 05 environment, and
one set of lab-account credentials on the dashboard.
_Avoid_: Lab environment (when implying a separate allocation per lab)

**Shared Lab 05 environment**:
The one Azure SQL database, PostgreSQL server and Cosmos DB account that every participant
investigates read-only in Lab 05, deployed once per event by `global-event-deploy.ps1`.

**Console identity**:
The service principal the MicroHack console runs the hooks as. It administers every participant's F2
capacity and workspace and the Lab 05 databases, so nothing has to be configured before an event.

**Workspace identity**:
The Fabric-managed service principal of a participant's workspace. Lab 00 creates it, because only a
workspace Admin can, and gives it the Contributor role; Lab 04's optional Airflow step runs the dbt
job through a connection that signs in as it.

**Activation**:
Resuming participant F2 capacities and starting the Lab 05 PostgreSQL server for a session, done by
organizers with the Azure CLI commands in `labautomation/README.md` (or
`Invoke-BootcampLifecycle.ps1 -Action Activate`). Its counterpart is **Pause**.

**Pause after provisioning**:
The rule that a hook leaves new or paused compute paused (or stopped) when it finishes, and leaves
compute that organizers activated running.

**Lab prerequisite**:
Anything a lab requires before its first participant action, whether from the participant environment
or the attendee's workstation. Each lab states its own; an unstated prerequisite is an authoring fault
in that lab.
