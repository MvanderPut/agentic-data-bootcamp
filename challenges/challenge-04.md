# Challenge 04: Lab 04 - Sales pipeline with dbt and Airflow

**[Home](../Readme.md)** - [Previous Challenge](challenge-03.md) - [Next Challenge](challenge-05.md)

## Goal

Go from an empty Fabric workspace to a tested sales pipeline, with GitHub Copilot as your
engineering partner: load a small sales dataset into a Lakehouse, build and test its
transformations with a native Fabric dbt Job, verify the marts through the SQL analytics endpoint
and, optionally, model them with Direct Lake and schedule the Build with Apache Airflow.

## When it runs

During its session, while your organizers have your F2 capacity active. You need the tools from
Lab 01. Lab 04 uses the same workspace as Labs 02 and 03 and creates only its own items
(`sales_lakehouse`, `load_sales_lakehouse`, `sales_dbt_job`, `sales_dbt_airflow` and the optional
`Sales` model). Your Contributor role is enough for every step.

## Actions

Open the [lab guide](../labs/04-dbt-airflow/README.md) at `labs/04-dbt-airflow/README.md`
([online](https://github.com/Natethebuilder/agentic-data-bootcamp/blob/main/labs/04-dbt-airflow/README.md)).
Recommended: follow its **Work in a GitHub Codespace** section: create a codespace on main, open the
folder `/workspaces/agentic-data-bootcamp/labs/04-dbt-airflow/` and sign in with
`az login --use-device-code` and `fab auth login --azure-cli`. Alternatively, work from the lab folder in
the extracted Student ZIP.
Before you build, ask Copilot which Fabric skills and tools cover native dbt, the Lakehouse adapter
and Airflow; the lab bundles [two dbt skills](../labs/04-dbt-airflow/skills/README.md). Then work
through its steps in order:

1. Steps 1–3: create the schema-enabled `sales_lakehouse` and load it with the
   [notebook](../labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb).
2. Steps 4–6: create `sales_dbt_job` with the Fabric Lakehouse adapter, import the
   [dbt project ZIP](../labs/04-dbt-airflow/fabric-dbt-hol-project.zip) and run a full Build.
3. Step 7: verify the marts with [verify_marts.sql](../labs/04-dbt-airflow/sql/verify_marts.sql).
4. Optional step 8: a Direct Lake semantic model, `Sales`.
5. Optional step 9: schedule one Build with an Apache Airflow Job, then stop it. It is heavy for an
   F2; skip it if your organizers say so.

## Success criteria

* The notebook verifies 5 customers, 5 products and 10 orders, with revenue 6423.00.
* The native dbt Build ends with six successful models and six passing tests.
* `verify_marts.sql` shows 10 orders and 6423.00 sales, and order 1002 as quantity 1 at 1200.00.
* Optional: the `Sales` model returns 6423.00 and 10 orders; one Airflow-scheduled Build succeeded
  and the Airflow environment is **Stopped** again.
