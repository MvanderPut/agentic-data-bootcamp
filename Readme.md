# Agentic Data Bootcamp

Build with data and AI on Microsoft Fabric, Azure databases and GitHub Copilot, in six hands-on labs.
Every lab is **self-guided**: its pages tell you everything you need, without a coach. During the
bootcamp your organizers tell you which lab to focus on in each session; you can go through the
others at your own pace.

**Free · AI credits provided.** Your organizers provide the Azure and Fabric environment, a
Microsoft 365 E5 licence for your lab account, and a GitHub Copilot seat with AI credits.

## How it works

- **Lab 00 has already prepared your environment.** It gave you your own Fabric workspace on your
  own F2 capacity (Labs 02, 03 and 04), your own Cosmos DB and Foundry accounts (Lab 06) and
  read-only access to the shared Lab 05 databases. You don't deploy anything yourself.
- **Your lab dashboard** shows your lab account and every value the labs ask for, such as
  **Fabric workspace** or **Lab 05 PostgreSQL host**. Sign in to Azure, Fabric and the databases
  with that lab account, and to GitHub Copilot with the GitHub account that holds your Copilot seat.
- **Work in a GitHub Codespace (recommended).** On
  [this repository](https://github.com/Natethebuilder/agentic-data-bootcamp), select **Code** >
  **Codespaces** > **Create codespace on main**. The codespace has every lab's tools preinstalled:
  GitHub Copilot CLI, the Azure, Fabric and GitHub CLIs, Python, Node.js, PowerShell and the VS Code
  extensions the labs use. It runs on your own GitHub account's Codespaces usage, which includes a free
  monthly quota. Alternatively, use the Student ZIP linked on the first lab page or clone this repository.
- **Open the folder of your session's lab.** Every lab lives in its own folder under `labs/`: open your
  terminal, Copilot or VS Code **in that lab's folder**, so the lab's own Copilot instructions apply. In a
  codespace, select **File** > **Open Folder…** and enter, for example,
  `/workspaces/agentic-data-bootcamp/labs/05-db-ai-engineering/`.
- **Sign in with a device code.** Run `az login --use-device-code` in that folder's terminal, or let
  Copilot run it from the chat when your lab's prompts ask (Lab 06). Open
  https://microsoft.com/devicelogin in a private browser window, enter the code and sign in with your
  lab account. Each lab page shows when, and which other sign-ins it needs.
- **Compute runs during sessions.** To save cost, your F2 capacity is paused and the Lab 05
  PostgreSQL server is stopped outside the sessions; your organizers activate them. Labs 01 and 06
  work at any time.
- **Your access is read-only in Azure.** You are a Contributor in your own Fabric workspace and can
  use your own lab data, but you cannot change, pause or resize anything in the Azure portal.

## Session schedule

Sessions run in CET (UTC+1).

<!-- Organizers: fill in each session as "YYYY-MM-DD, HH:MM–HH:MM CET" before importing the content pack. -->

| Session | Focus | Date and time |
|---|---|---|
| 1 | Lab 01: Foundations | Announced by your organizers |
| 2 | Lab 02: Agentic AI for analysts | Announced by your organizers |
| 3 | Lab 03: Zava lakehouse | Announced by your organizers |
| 4 | Lab 04: Sales pipeline with dbt and Airflow | Announced by your organizers |
| 5 | Lab 05: AI-assisted database engineering | Announced by your organizers |
| 6 | Lab 06: Cosmos DB agentic AI | Announced by your organizers |

## Labs

0. [Lab 00: Your bootcamp environment](challenges/challenge-00.md) **<- Start here**
1. [Lab 01: Foundations](challenges/challenge-01.md)
2. [Lab 02: Agentic AI for analysts](challenges/challenge-02.md)
3. [Lab 03: Zava lakehouse](challenges/challenge-03.md)
4. [Lab 04: Sales pipeline with dbt and Airflow](challenges/challenge-04.md)
5. [Lab 05: AI-assisted database engineering](challenges/challenge-05.md)
6. [Lab 06: Cosmos DB agentic AI](challenges/challenge-06.md)

## Solutions - Spoiler warning

* [Solution 00: Your bootcamp environment](walkthrough/solution-00.md)
* [Solution 01: Foundations](walkthrough/solution-01.md)
* [Solution 02: Agentic AI for analysts](walkthrough/solution-02.md)
* [Solution 03: Zava lakehouse](walkthrough/solution-03.md)
* [Solution 04: Sales pipeline with dbt and Airflow](walkthrough/solution-04.md)
* [Solution 05: AI-assisted database engineering](walkthrough/solution-05.md)
* [Solution 06: Cosmos DB agentic AI](walkthrough/solution-06.md)

## For organizers

Provisioning, access, activation, cost and cleanup are in the Lab 00 runbook,
[labautomation/README.md](labautomation/README.md). The console publishes neither that folder nor
this repository's contributor files to participants.

## Contributors

The labs are adapted from these repositories; each lab folder keeps its source's content:

* Lab 01: [WinterBootcampFoundations](https://github.com/Natethebuilder/WinterBootcampFoundations), Remco van Dam
* Lab 02: [agentic-ai-analysts-consuming-data](https://github.com/Natethebuilder/agentic-ai-analysts-consuming-data), Zeeshan Ali
* Lab 03: [fabric-winter-bootcamp-labs](https://github.com/anezami/fabric-winter-bootcamp-labs), Arash Nezami
* Lab 04: [WinterBootampDBTAirflow](https://github.com/Natethebuilder/WinterBootampDBTAirflow) (originally [Remc0000/WinterBootampDBTAirflow](https://github.com/Remc0000/WinterBootampDBTAirflow)), Remco van Dam
* Lab 05: [db-ai-engineering-bootcamp](https://github.com/Natethebuilder/db-ai-engineering-bootcamp), Ajinkya
* Lab 06: [agentic-ai-bootcamp-cosmosdb](https://github.com/rebremer/agentic-ai-bootcamp-cosmosdb), René Bremer
* Bootcamp structure: [foundry-bootcamp](https://github.com/Natethebuilder/foundry-bootcamp), on the [MicroHack](https://github.com/microsoft/MicroHack) format
