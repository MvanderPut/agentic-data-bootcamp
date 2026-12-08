# Challenge 02: Lab 02 - Agentic AI for analysts

**[Home](../Readme.md)** - [Previous Challenge](challenge-01.md) - [Next Challenge](challenge-03.md)

## Goal

Let AI build a semantic model over 10 million NYC taxi trips, make it ready for AI and build an
interactive Power BI report. Then talk to your governed data in plain language, create a Fabric data
agent and hunt for the stories hidden in the data.

## When it runs

During its session, while your organizers have your F2 capacity active. You need the tools from
Lab 01.

## Actions

Download and extract the Student ZIP, then follow the [lab guide](../labs/02-agentic-ai-for-analysts/README.md)
at `labs/02-agentic-ai-for-analysts/README.md`
([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/02-agentic-ai-for-analysts/README.md)).
Open your terminal **in that lab folder**: Copilot uses the lab's tested Fabric skills from there.
Recommended: work in a GitHub Codespace (on the [bootcamp repository](https://github.com/Natethebuilder/agentic-data-bootcamp), select **Code** > **Codespaces** > **Create codespace on main**),
which has the lab's tools preinstalled. Copy the lab folder out of the clone and sign in with
`az login --use-device-code` and `fab auth login --azure-cli`, as the lab guide's **Before you start** section shows.

* Challenge 0: bootstrap the `TaxiLakehouse` into your **Fabric workspace**.
* Challenge 1: build the `NYC Taxi Analytics` semantic model and make it AI-ready.
* Challenge 2: build the `NYC Taxi Operations` report.
* Challenge 3: ask Copilot, create the `NYC Taxi Analyst` data agent and solve the insight hunt.

## Success criteria

* Every Copilot checkpoint table shows `PASS`, including September in Manhattan: 3,196,961 trips.
* Your report, model and data agent are in your workspace, and you can explain the four mysteries.
