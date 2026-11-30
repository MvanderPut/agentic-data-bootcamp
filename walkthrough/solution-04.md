# Solution 04: Sales pipeline with dbt and Airflow

**[Home](../Readme.md)** - [Previous Solution](solution-03.md) - [Next Solution](solution-05.md)

The [lab guide](../labs/04-dbt-airflow/README.md) holds the expected values of every step, the
rehearsal evidence and both optional runbooks. This page lists the checks and the usual failures.

## Expected results

| Step | Check |
| --- | --- |
| 2–3 | The notebook verifies `seed.customers` 5, `seed.products` 5 and `seed.orders` 10 rows, revenue 6423.00 |
| 6 | The dbt Build: six models succeeded and six tests passed (dbt Core 1.11, `dbt-fabricspark` 1.12.2) |
| 7 | `dbo.fct_sales`: 10 orders and 6423.00 sales; order 1002 has quantity 1, unit price 1200.00 and sales 1200.00 |
| 8, optional | DAX `[Total Sales]` 6423.00 and `[Order Count]` 10, with breakdowns that match `verify_marts.sql` |
| 9, optional | One scheduled `@once` run: the Airflow task succeeded, its linked native Build has six models and six tests, and the environment is **Stopped** |

## Common failures

* **The notebook stops with "Attach sales_lakehouse":** attach `sales_lakehouse` as the default
  Lakehouse and run it again.
* **The notebook stops with "different or duplicate rows":** existing data conflicts with the
  sample, so the notebook inserted nothing. Inspect the `seed` tables instead of deleting them.
* **Spark doesn't start, or reports `TooManyRequestsForCapacity`:** another Spark session is still
  using your F2. Stop the notebook session, and any Lab 02 or Lab 03 notebook, then retry. A paused
  capacity is for your organizers to resume.
* **The dbt profile can't use the Lakehouse:** its SQL analytics endpoint is still provisioning.
  Wait until the Lakehouse reports a SQL endpoint connection string.
* **The new tables are missing in the SQL analytics endpoint:** let metadata sync finish and
  refresh the table list. The marts are in `dbo`; `staging` and `marts` are only model folders.
* **The Direct Lake refresh reports missing sources or denied access:** check the physical table
  mappings, schema `dbo`, model ownership and OneLake permissions, as in the step 8 runbook. Don't
  switch to Import mode.
* **The Airflow connection is refused or the workspace identity is missing:** ask your organizers
  to rerun the deployment and to check the tenant setting *Service principals can call Fabric
  public APIs*. Don't change workspace or tenant settings yourself.
