---
name: dbt-lakehouse-models
description: >
  Develop, test, and optimize dbt models for Fabric Lakehouses. Covers model materialization
  strategies (table, view, incremental), testing frameworks (dbt built-in tests, custom tests),
  source definitions, documentation, staging layer patterns, and mart development. Includes
  performance optimization, debugging failed models, and monitoring lakehouse table health.
  Use for: dbt model development, staging/mart patterns, table testing, model documentation,
  debugging failed runs, performance optimization, monitoring dbt lineage.
---

# dbt Lakehouse Models Development Guide

## Table of Contents

1. [Model Basics](#model-basics)
2. [Materialization Strategies](#materialization-strategies)
3. [Staging Layer (stg_) Models](#staging-layer-stg_-models)
4. [Mart Layer (fct_/dim_) Models](#mart-layer-fct_dim_-models)
5. [Sources & Dependencies](#sources--dependencies)
6. [Testing Models](#testing-models)
7. [Documentation](#documentation)
8. [Performance Optimization](#performance-optimization)
9. [Debugging & Monitoring](#debugging--monitoring)
10. [Advanced Patterns](#advanced-patterns)

---

## Model Basics

### What is a dbt Model?

A dbt model is a `.sql` file containing a SELECT statement that transforms raw data into business-ready tables. Models are stored in the `models/` directory.

### Model Location Structure

```
dbt_project/
└── models/
    ├── staging/
    │   ├── stg_customers.sql      # Clean raw customer data
    │   ├── stg_orders.sql         # Clean raw order data
    │   └── stg_products.sql       # Clean raw product data
    ├── marts/
    │   ├── fct_orders.sql         # Fact table: order transactions
    │   ├── dim_customers.sql      # Dimension table: customers
    │   └── dim_dates.sql          # Dimension table: dates
    └── staging_sources.yml        # Source definitions
```

### Basic Model Template

```sql
-- models/staging/stg_customers.sql

{{ config(
    materialized='table',           # or 'view', 'incremental'
    schema='staging',               # Create in staging schema
    tags=['daily']                  # Tag for selective runs
) }}

SELECT
  customer_id,
  customer_name,
  customer_email,
  country,
  created_at,
  CURRENT_TIMESTAMP() as dbt_load_at
FROM {{ source('raw', 'raw_customers') }}
WHERE customer_id IS NOT NULL
```

### Model Naming Conventions

| Pattern | Purpose | Example |
|---------|---------|---------|
| `stg_` | Staging models (clean raw data) | `stg_customers` |
| `fct_` | Fact tables (transactional events) | `fct_orders` |
| `dim_` | Dimension tables (descriptive attributes) | `dim_dates` |
| `int_` | Intermediate models (temporary joins) | `int_order_items` |

---

## Materialization Strategies

### Table (Recommended for Lakehouses)

**Best for**: Facts, dimensions, frequently queried data, Lakehouse data layer

```sql
{{ config(materialized='table') }}

SELECT * FROM {{ ref('stg_orders') }}
```

**Characteristics**:
- ✅ Fastest query performance
- ✅ Optimal for Lakehouse (Delta Lake)
- ✅ Consumes storage
- ✅ Full refresh on every run (or incremental)

**When to use**: Most models, especially in marts layer

### View

**Best for**: Lightweight transformations, documentation layer, rarely queried

```sql
{{ config(materialized='view') }}

SELECT * FROM {{ ref('stg_orders') }}
```

**Characteristics**:
- ✅ Zero storage overhead
- ✅ Always reflects latest source data
- ❌ Slower query performance
- ❌ Not suitable for heavy joins

**When to use**: Simple transformations, lineage documentation

### Incremental

**Best for**: Large fact tables, append-only data, performance optimization

```sql
{{ config(
    materialized='incremental',
    unique_key='order_id',
    on_schema_change='fail'
) }}

SELECT
  order_id,
  customer_id,
  order_date,
  total_amount
FROM {{ source('raw', 'raw_orders') }}

{% if execute %}
  {% if not flags.full_refresh %}
    WHERE order_date >= (SELECT MAX(order_date) FROM {{ this }})
  {% endif %}
{% endif %}
```

**Characteristics**:
- ✅ Fast incremental updates (Delta merge)
- ✅ Efficient for time-series data
- ✅ Maintains history
- ✅ ACID transactions via Delta Lake

**When to use**: Large fact tables, real-time pipelines, time-series data

**Incremental Strategies**:

```yaml
# append (default) - add new rows only
{{ config(materialized='incremental') }}

# merge - upsert based on unique_key
{{ config(
    materialized='incremental',
    unique_key='order_id',
    merge_exclude_columns=['dbt_load_at']
) }}

# delete+insert - delete old records, insert new
{{ config(
    materialized='incremental',
    unique_key=['order_id', 'line_item_id'],
    incremental_strategy='delete+insert'
) }}
```

---

## Staging Layer (stg_*) Models

The staging layer cleans and standardizes raw data before mart layer transformations.

### Staging Model Purpose

- ✅ Select only needed columns
- ✅ Rename columns to business terms
- ✅ Cast data types
- ✅ Remove duplicates
- ✅ Handle nulls
- ✅ Document lineage

### Example: Staging Customers

```sql
-- models/staging/stg_customers.sql

{{ config(
    materialized='table',
    schema='staging',
    tags=['daily']
) }}

WITH source_customers AS (
  SELECT
    customer_id,
    name as customer_name,
    email as customer_email,
    country_code,
    created_date,
    updated_date
  FROM {{ source('raw', 'raw_customers') }}
  WHERE customer_id IS NOT NULL
)

SELECT
  customer_id,
  customer_name,
  customer_email,
  country_code,
  created_date,
  updated_date,
  CURRENT_TIMESTAMP() as dbt_load_at
FROM source_customers
```

### Example: Staging Orders

```sql
-- models/staging/stg_orders.sql

{{ config(
    materialized='table',
    schema='staging'
) }}

WITH source_orders AS (
  SELECT
    order_id,
    customer_id,
    order_date,
    total_amount,
    status,
    created_at
  FROM {{ source('raw', 'raw_orders') }}
  WHERE order_id IS NOT NULL
),

renamed_columns AS (
  SELECT
    order_id,
    customer_id,
    order_date,
    total_amount as order_total,
    status as order_status,
    created_at
  FROM source_orders
),

data_quality_check AS (
  SELECT
    *
  FROM renamed_columns
  WHERE order_total > 0  -- Remove invalid orders
)

SELECT * FROM data_quality_check
```

---

## Mart Layer (fct_/dim_*) Models

The mart layer creates business-ready tables optimized for reporting and analytics.

### Fact Tables (fct_*)

Fact tables store measurable, quantifiable events.

```sql
-- models/marts/fct_orders.sql

{{ config(
    materialized='table',
    schema='analytics',
    indexes=[
      {'columns': ['order_date', 'customer_id']}
    ]
) }}

SELECT
  o.order_id,
  o.customer_id,
  d.date_key,
  c.customer_key,
  o.order_total,
  o.order_status,
  COUNT(*) as line_item_count
FROM {{ ref('stg_orders') }} o
LEFT JOIN {{ ref('dim_dates') }} d
  ON DATE(o.order_date) = d.date_actual
LEFT JOIN {{ ref('dim_customers') }} c
  ON o.customer_id = c.customer_id
GROUP BY
  o.order_id,
  o.customer_id,
  d.date_key,
  c.customer_key,
  o.order_total,
  o.order_status
```

### Dimension Tables (dim_*)

Dimension tables store descriptive attributes.

```sql
-- models/marts/dim_customers.sql

{{ config(
    materialized='table',
    schema='analytics'
) }}

WITH customer_data AS (
  SELECT
    ROW_NUMBER() OVER (ORDER BY customer_id) as customer_key,
    customer_id,
    customer_name,
    customer_email,
    country_code,
    created_date,
    CURRENT_TIMESTAMP() as dbt_load_at
  FROM {{ ref('stg_customers') }}
  WHERE customer_id IS NOT NULL
)

SELECT * FROM customer_data
```

### Incremental Fact Table Example

```sql
-- models/marts/fct_daily_sales.sql

{{ config(
    materialized='incremental',
    schema='analytics',
    unique_key='order_id',
    on_schema_change='fail'
) }}

SELECT
  order_id,
  DATE(order_date) as order_date,
  customer_id,
  SUM(order_total) as daily_sales,
  COUNT(*) as order_count,
  CURRENT_TIMESTAMP() as dbt_load_at
FROM {{ ref('stg_orders') }}

{% if execute %}
  {% if not flags.full_refresh %}
    WHERE DATE(order_date) >= (
      SELECT MAX(order_date) FROM {{ this }}
    )
  {% endif %}
{% endif %}

GROUP BY
  order_id,
  DATE(order_date),
  customer_id
```

---

## Sources & Dependencies

### Define Sources (yaml)

```yaml
# models/staging_sources.yml

version: 2

sources:
  - name: raw
    description: Raw data from source systems
    database: default  # Lakehouse database
    schema: default    # Lakehouse schema
    tables:
      - name: raw_customers
        description: Raw customer data from CRM
        columns:
          - name: customer_id
            description: Unique customer identifier
            tests:
              - unique
              - not_null
          - name: name
            description: Customer full name
      
      - name: raw_orders
        description: Raw order data from e-commerce
        columns:
          - name: order_id
            description: Unique order identifier
            tests:
              - unique
              - not_null
          - name: customer_id
            tests:
              - relationships:
                  to: source('raw', 'raw_customers')
                  field: customer_id
```

### Reference Sources in Models

```sql
-- Use source() macro to reference raw tables
SELECT
  customer_id,
  name
FROM {{ source('raw', 'raw_customers') }}

-- Use ref() macro to reference other models
SELECT
  customer_id,
  customer_name
FROM {{ ref('stg_customers') }}
```

### Model Dependencies

```sql
-- models/marts/fct_orders.sql

SELECT
  o.*,
  c.customer_name,
  c.customer_email
FROM {{ ref('stg_orders') }} o          -- Depends on stg_orders model
LEFT JOIN {{ ref('stg_customers') }} c  -- Depends on stg_customers model
  ON o.customer_id = c.customer_id
```

**View DAG (Directed Acyclic Graph)**:

```
raw_customers ──┐
                 ├─→ stg_customers ──┐
                                      └─→ dim_customers ──┐
                                                           ├─→ fct_orders
raw_orders ─────→ stg_orders ────────────────────────────┘
```

---

## Testing Models

### Built-in Tests (Generic Tests)

dbt provides four built-in tests:

```yaml
# models/staging_sources.yml

version: 2

models:
  - name: stg_customers
    columns:
      - name: customer_id
        tests:
          - unique        # No duplicates
          - not_null      # No null values
      
      - name: customer_email
        tests:
          - unique        # Each email is unique
          - not_null      # Email required
          - accepted_values:  # Email must match pattern
              values: ['valid_format']
              config:
                severity: warn
```

### Run Tests

```bash
# Run all tests
dbt test

# Run tests for specific model
dbt test --select stg_customers

# Run specific test type
dbt test --select test_type:unique

# Output:
# Running with dbt-fabricspark
# Completed successfully
# 1 of 1 START test unique_stg_customers_customer_id......
# 1 of 1 PASS unique_stg_customers_customer_id...
# Done. PASS=1 WARN=0 ERROR=0 SKIP=0
```

### Custom Tests

```sql
-- tests/custom/test_order_total_positive.sql

-- Check that order totals are always positive
SELECT
  *
FROM {{ ref('stg_orders') }}
WHERE order_total <= 0
```

```yaml
# models/staging_sources.yml

models:
  - name: stg_orders
    tests:
      - dbt_utils.expression_is_true:
          expression: "order_total > 0"
```

### dbt Expectations (Advanced Testing)

```yaml
# models/marts/fct_orders.yml

version: 2

models:
  - name: fct_orders
    columns:
      - name: order_total
        tests:
          - dbt_expectations.expect_column_values_to_be_in_type_list:
              column_type_list: ['decimal', 'float']
          - dbt_expectations.expect_column_values_to_be_greater_than:
              min_value: 0
          - dbt_expectations.expect_column_values_to_be_between:
              min_value: 0
              max_value: 1000000
```

---

## Documentation

### Model Documentation (yaml)

```yaml
# models/marts/mart_sources.yml

version: 2

models:
  - name: fct_orders
    description: >
      Fact table containing one row per order transaction.
      Updated daily at 2 AM UTC.
    
    columns:
      - name: order_id
        description: Unique order identifier
        tests:
          - unique
          - not_null
      
      - name: customer_id
        description: Reference to customer dimension
        tests:
          - not_null
          - relationships:
              to: ref('dim_customers')
              field: customer_id
      
      - name: order_total
        description: Total order amount in USD
        tests:
          - not_null
      
      - name: order_status
        description: Status of the order
        tests:
          - accepted_values:
              values: ['pending', 'confirmed', 'shipped', 'delivered', 'cancelled']

  - name: dim_customers
    description: >
      Customer dimension table with one row per unique customer.
      Slowly changing dimension (SCD Type 1).
    
    columns:
      - name: customer_key
        description: Surrogate key for fact table joins
      
      - name: customer_id
        description: Natural key - business customer ID
```

### Generate Documentation

```bash
# Generate dbt documentation
dbt docs generate

# Serve documentation locally
dbt docs serve  # Available at http://localhost:8000
```

---

## Performance Optimization

### Indexing for Lakehouses

```sql
-- models/marts/fct_orders.sql

{{ config(
    materialized='table',
    schema='analytics',
    indexes=[
      {'columns': ['order_date']},
      {'columns': ['customer_id']},
      {'columns': ['order_date', 'customer_id']}
    ]
) }}

SELECT ...
```

### Partitioning Strategies

```sql
-- models/marts/fct_daily_sales.sql

{{ config(
    materialized='table',
    schema='analytics',
    partition_by={
        "field": "order_date",
        "data_type": "date",
        "granularity": "day"
    }
) }}

SELECT ...
```

### Query Performance Monitoring

```sql
-- Check table size and stats
SELECT
  table_name,
  table_size_mb,
  row_count
FROM information_schema.tables
WHERE table_schema = 'analytics';

-- Analyze table statistics (Spark SQL)
ANALYZE TABLE analytics.fct_orders COMPUTE STATISTICS;

-- Check query plan
EXPLAIN SELECT * FROM analytics.fct_orders WHERE order_date = CURRENT_DATE();
```

---

## Debugging & Monitoring

### Common Issues & Solutions

#### Issue: "ref() model not found"

```sql
-- ❌ Wrong
FROM {{ ref('customers') }}

-- ✅ Correct (must match file name)
FROM {{ ref('stg_customers') }}
```

#### Issue: "Circular dependency"

```
Model A → Model B → Model C → Model A ❌
```

**Solution**: Review ref() dependencies to break cycles

#### Issue: "Column not found"

```bash
# Debug: Show columns available from model
dbt compile  # Generates SQL in target/

# Check generated SQL
cat target/compiled/project_name/models/staging/stg_customers.sql
```

#### Issue: "dbt run failed"

```bash
# Run with debug output
dbt run --debug

# Check target SQL
dbt compile  # Look at target/compiled/

# Verify query syntax in Fabric notebook
# Copy SQL from target/compiled/ and run manually
```

### Monitoring Model Health

```bash
# Check model freshness
dbt source freshness

# Run specific models
dbt run --select stg_customers fct_orders

# Run with dependencies
dbt run --select +fct_orders  # Include upstream dependencies

# Run downstream models
dbt run --select fct_orders+  # Include downstream dependents
```

### View Lineage

```bash
# Generate documentation (includes lineage)
dbt docs generate

# View in Fabric UI: Right-click table → Data Lineage
```

---

## Advanced Patterns

### Snapshot Strategy (Track Changes Over Time)

```sql
-- snapshots/snap_customers.sql

{% snapshot snap_customers %}
  {{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='timestamp',
      updated_at='updated_at'
    )
  }}

  SELECT
    customer_id,
    customer_name,
    customer_email,
    updated_at
  FROM {{ source('raw', 'raw_customers') }}

{% endsnapshot %}
```

### Macros for Reusable Logic

```sql
-- macros/generate_surrogate_key.sql

{% macro generate_surrogate_key(fields) %}
  {% set field_string = "|".join(fields) %}
  md5(concat({{ field_string }}))
{% endmacro %}
```

**Use in model:**

```sql
SELECT
  {{ generate_surrogate_key(['customer_id', 'order_date']) }} as order_key,
  *
FROM {{ ref('stg_orders') }}
```

### dbt Variables for Flexibility

```bash
# Pass variables at runtime
dbt run --vars '{"key_date": "2024-01-01"}'

# Or in dbt_project.yml
vars:
  key_date: "2024-01-01"
  threshold: 1000
```

**Use in model:**

```sql
SELECT
  *
FROM {{ ref('stg_orders') }}
WHERE order_date >= '{{ var("key_date") }}'
  AND order_total >= {{ var("threshold") }}
```

---

## Next Steps

1. ✅ Create staging models for each raw source table
2. ✅ Create dimension models from staging
3. ✅ Create fact models with joins
4. ✅ Add tests to critical columns
5. ✅ Document all models and columns
6. ✅ Monitor performance and optimize
7. ✅ Deploy to production with Airflow/scheduler

For orchestration, see **dbt-lakehouse-airflow** skill for scheduling dbt runs with Apache Airflow.
