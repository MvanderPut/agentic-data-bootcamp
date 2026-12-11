---
name: dbt-lakehouse-setup
description: >
  Setup and configure dbt projects for Fabric Lakehouses using dbt-fabricspark adapter.
  Covers lakehouse prerequisites, dbt project initialization, profiles configuration,
  workspace/lakehouse binding, and seed data loading. Includes schema-enabled lakehouse
  verification, Spark SQL dialect guidance, and incremental table patterns optimized
  for Delta Lake and OneLake. Use for: dbt Lakehouse setup, dbt-fabricspark configuration,
  Lakehouse schema binding, dbt seed loading, Delta table design, Spark SQL models.
---

# dbt Lakehouse Setup & Configuration Guide

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Lakehouse Verification](#lakehouse-verification)
3. [dbt Project Initialization](#dbt-project-initialization)
4. [profiles.yml Configuration](#profilesyml-configuration)
5. [Workspace & Lakehouse Binding](#workspace--lakehouse-binding)
6. [Seed Data Loading](#seed-data-loading)
7. [Schema-Enabled Lakehouse Features](#schema-enabled-lakehouse-features)
8. [Delta Lake & Incremental Tables](#delta-lake--incremental-tables)
9. [Spark SQL Considerations](#spark-sql-considerations)
10. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Tools
- **Azure CLI** (`az login` authenticated)
- **dbt Core** (`pip install dbt-core dbt-fabricspark`)
- **Python 3.8+**
- **Git** (for version control)
- **Fabric workspace** with Contributor role
- **Schema-enabled Lakehouse** (supports `CREATE SCHEMA`)

### Verification Checklist

```bash
# Verify dbt installation
dbt --version

# Verify dbt-fabricspark adapter
python -c "import dbt_fabricspark; print(dbt_fabricspark.__version__)"

# Verify Azure CLI authentication
az account show

# Verify Fabric CLI (optional but recommended)
fab --version
```

---

## Lakehouse Verification

### Schema-Enabled Lakehouse Requirement

Fabric Lakehouses come in two types:
- **Schema-enabled** (recommended): Supports full SQL DDL, schema management, `dbt` workflows
- **Non-schema-enabled**: Limited SQL support, no schema management

### Check Lakehouse Type

**Via Fabric UI:**
1. Navigate to your workspace
2. Right-click lakehouse → **Properties**
3. Look for "Schema" or "SQL Endpoint" availability

**Via Python + API:**

```python
import requests
from azure.identity import AzureCliCredential

credential = AzureCliCredential()
token = credential.get_token("https://api.fabric.microsoft.com").token
headers = {"Authorization": f"Bearer {token}"}

# Get workspace ID
ws_response = requests.get(
    "https://api.fabric.microsoft.com/v1/workspaces",
    headers=headers
)
workspace_id = [w["id"] for w in ws_response.json()["value"] 
                if w["displayName"] == "your-workspace-name"][0]

# Get lakehouse details
items_response = requests.get(
    f"https://api.fabric.microsoft.com/v1/workspaces/{workspace_id}/items",
    headers=headers
)

lakehouse = [i for i in items_response.json()["value"] 
             if i["displayName"] == "sales_lake"][0]

print(f"Lakehouse ID: {lakehouse['id']}")
print(f"Type: {lakehouse['type']}")
# Schema-enabled lakehouses will show SQL endpoint properties
```

---

## dbt Project Initialization

### Create New dbt Project

```bash
# Initialize dbt project structure
dbt init my_dbt_project --adapter fabricspark

cd my_dbt_project

# Project directory structure created:
# my_dbt_project/
# ├── dbt_project.yml          # Project configuration
# ├── profiles.yml             # (Move to ~/.dbt/profiles.yml)
# ├── models/
# │   └── example/
# │       ├── my_first_dbtmodel.sql
# │       └── my_first_dbttest.sql
# ├── macros/
# ├── tests/
# ├── data/                     # Seed CSV files go here
# ├── seeds/                    # Alternative seed location
# └── README.md
```

### Project Configuration (`dbt_project.yml`)

**Key settings for Lakehouse:**

```yaml
# dbt_project.yml
name: 'sales_analytics'
version: '1.0.0'
config-version: 2

profile: 'fabricspark'  # Must match profiles.yml entry

model-paths: ['models']
seed-paths: ['data', 'seeds']
test-paths: ['tests']
macro-paths: ['macros']
snapshot-paths: ['snapshots']
target-path: 'target'
clean-targets:
  - 'target'
  - 'dbt_packages'

# Lakehouse-specific configurations
models:
  sales_analytics:
    # Schema where models will be created
    # Note: Lakehouse uses "default" schema; custom schemas need to be pre-created
    materialized: table
    
    # Set table properties for Delta Lake
    external_location: null  # OneLake manages this
    
    # Example: Create staging models as external tables
    staging:
      materialized: external  # Optional for Spark SQL
      
    # Example: Create mart models as managed tables
    marts:
      materialized: table
      indexes:
        - columns: [date_key, customer_key]  # For optimization

seeds:
  sales_analytics:
    # Seed loading configuration
    quote_columns: false
    # CSV encoding for seed files
```

---

## profiles.yml Configuration

### Location
- **Linux/macOS**: `~/.dbt/profiles.yml`
- **Windows**: `%USERPROFILE%\.dbt\profiles.yml`

### Fabric Lakehouse Profile

```yaml
# ~/.dbt/profiles.yml
fabricspark:
  outputs:
    dev:
      type: fabricspark
      host: api.fabric.microsoft.com
      workspace: 'agentic-data-labuser-0146-065d00269d5b'  # Your workspace name
      lakehouse: 'sales_lake'  # Your lakehouse name
      database: 'default'  # Lakehouse default database
      schema: 'default'  # Schema within database
      threads: 4
      auth_type: "serviceprincipal"  # Or "devicelogin" / "cli"
      
      # Service Principal (optional, for CI/CD)
      tenant_id: "{{ env_var('TENANT_ID') }}"
      client_id: "{{ env_var('CLIENT_ID') }}"
      client_secret: "{{ env_var('CLIENT_SECRET') }}"
      
  target: dev  # Default target
```

### Device Login Profile (Recommended for Local Development)

```yaml
fabricspark:
  outputs:
    dev:
      type: fabricspark
      host: api.fabric.microsoft.com
      workspace: 'agentic-data-labuser-0146-065d00269d5b'
      lakehouse: 'sales_lake'
      database: 'default'
      schema: 'default'
      threads: 4
      auth_type: "devicelogin"  # Interactive login
      
  target: dev
```

### Verify Profile Configuration

```bash
# Test dbt connection to Lakehouse
dbt debug

# Expected output:
# dbt version: 1.x.x
# dbt-fabricspark version: x.x.x
# Running with dbt-fabricspark adapter
#
# Configuration:
#   profiles.yml file: ~/.dbt/profiles.yml
#   Profile: fabricspark
#   Target: dev
#   Workspace: agentic-data-labuser-0146-065d00269d5b
#   Lakehouse: sales_lake
#   Database: default
#   Schema: default
#
# Connection test: ✓ Connection successful
```

---

## Workspace & Lakehouse Binding

### Automatic Binding
Most dbt operations automatically bind to the workspace/lakehouse specified in `profiles.yml`.

### Manual Binding (If Needed)

**Via Fabric Python SDK:**

```python
from fabric import FabricClient
from azure.identity import AzureCliCredential

client = FabricClient(
    credential=AzureCliCredential(),
    tenant_id="<your-tenant-id>"
)

# Get workspace
workspaces = client.workspaces.list()
workspace = next(w for w in workspaces if w.display_name == "agentic-data-labuser-0146-065d00269d5b")

# Get lakehouse
items = client.items.list(workspace_id=workspace.id)
lakehouse = next(i for i in items if i.display_name == "sales_lake" and i.type == "Lakehouse")

print(f"Workspace ID: {workspace.id}")
print(f"Lakehouse ID: {lakehouse.id}")
```

### Verify Binding in Notebook

```python
# In Fabric notebook cell
%run Workspace Settings

# Or access directly
display(mssparkutils.notebook.getContext())
```

---

## Seed Data Loading

### Prepare Seed Data

**Directory structure:**

```
dbt_project/
└── data/
    ├── customers.csv
    ├── orders.csv
    └── order_items.csv
```

**Example CSV format (`data/customers.csv`):**

```csv
customer_id,customer_name,customer_email,country
1,Alice Smith,alice@example.com,US
2,Bob Jones,bob@example.com,UK
3,Carol White,carol@example.com,US
```

### Load Seeds into Lakehouse

```bash
# Load all seed files
dbt seed

# Load specific seed
dbt seed --select customers

# Clean and reload
dbt seed --full-refresh

# Expected output:
# Running with dbt-fabricspark adapter version x.x.x
# Found 3 seed files in /path/to/data
# Executed seed customers CSV -> created table [default.customers]
# Executed seed orders CSV -> created table [default.orders]
# Executed seed order_items CSV -> created table [default.order_items]
# Done. PASS=3 WARN=0 ERROR=0
```

### Verify Seeds in Lakehouse

**In Fabric notebook:**

```sql
-- Check tables in lakehouse
SELECT * FROM information_schema.tables WHERE table_schema = 'default';

-- View seeded data
SELECT COUNT(*) FROM customers;
SELECT * FROM customers LIMIT 5;
```

**Via dbt:**

```bash
dbt source freshness  # Checks if source tables exist and are accessible
```

---

## Schema-Enabled Lakehouse Features

### Available Schema Operations

**List existing schemas:**

```sql
-- In Fabric SQL notebook
SELECT schema_name FROM information_schema.schemata;
```

**Create new schema:**

```sql
-- Only works in schema-enabled lakehouse
CREATE SCHEMA IF NOT EXISTS analytics;
CREATE SCHEMA IF NOT EXISTS staging;
```

**Use schema in dbt models:**

```yaml
# dbt_project.yml
models:
  sales_analytics:
    staging:
      schema: staging
      materialized: table
      
    marts:
      schema: analytics
      materialized: table
```

**Create model in specific schema:**

```sql
-- models/staging/stg_customers.sql
{{ config(
    materialized='table',
    schema='staging'
) }}

SELECT
  customer_id,
  customer_name,
  customer_email
FROM {{ source('raw', 'customers') }}
```

### OneLake File Structure

Schemas are reflected in OneLake:

```
<workspace>
└── <lakehouse>
    └── Tables/
        ├── <schema1>/
        │   └── <table1>/
        │       ├── _delta_log/
        │       └── *.parquet
        └── <schema2>/
            └── <table2>/
```

---

## Delta Lake & Incremental Tables

### Incremental Table Strategy for Lakehouse

**Lakehouse uses Delta Lake by default.** Enable incremental models for efficient data updates:

```sql
-- models/marts/fct_orders.sql
{{ config(
    materialized='incremental',
    unique_key='order_id',
    on_schema_change='fail'
) }}

SELECT
  o.order_id,
  o.customer_id,
  o.order_date,
  o.total_amount,
  CURRENT_TIMESTAMP() as dbt_load_at
FROM {{ ref('stg_orders') }} o

{% if execute %}
  {% if flags.full_refresh %}
    -- Full refresh: load all data
  {% else %}
    -- Incremental: only new/updated records
    WHERE o.order_date >= (SELECT MAX(order_date) FROM {{ this }})
  {% endif %}
{% endif %}
```

### Delta Lake Advantages in Lakehouse

| Feature | Benefit |
|---------|---------|
| **ACID Transactions** | Safe concurrent reads/writes |
| **Schema Evolution** | Add columns without full refresh |
| **Time Travel** | Query historical versions |
| **Data Versioning** | Automatic snapshot management |
| **Compaction** | Optimize query performance |

### Monitor Delta Table Performance

```sql
-- Check table statistics
ANALYZE TABLE analytics.fct_orders COMPUTE STATISTICS;

-- View table history
SELECT * FROM analytics.fct_orders.history;

-- Check data skipping stats
SELECT * FROM analytics.fct_orders.detail;
```

---

## Spark SQL Considerations

### Spark SQL Dialect for dbt-fabricspark

Key differences from T-SQL or standard SQL:

| Feature | Spark SQL | Note |
|---------|-----------|------|
| **CTE Syntax** | `WITH cte AS (...)` | Same as standard SQL |
| **CASE/WHEN** | Supported | Use in expressions |
| **Window Functions** | `ROW_NUMBER() OVER (...)` | Full support |
| **UDFs** | Python/Scala UDFs | Via `create_function` macro |
| **Date Functions** | `DATE_ADD`, `DATE_TRUNC`, `TO_DATE` | Spark-specific |
| **String Functions** | `SUBSTRING`, `CONCAT`, `SPLIT` | Spark versions |
| **Null Handling** | `IS NULL`, `COALESCE`, `NULLS FIRST/LAST` | Standard |

### dbt Macros for Spark SQL

**Use dbt-fabricspark specific macros:**

```sql
-- Generate alias SQL (Spark-compatible)
{% macro generate_alias_expression(custom_alias_name) %}
  {% if custom_alias_name %}
    AS {{ custom_alias_name }}
  {% endif %}
{% endmacro %}

-- Datediff calculation (Spark)
{% macro datediff(date1, date2) %}
  DATEDIFF({{ date1 }}, {{ date2 }})
{% endmacro %}

-- Get current timestamp (Spark)
{% macro current_timestamp() %}
  CURRENT_TIMESTAMP()
{% endmacro %}
```

**Use in models:**

```sql
-- models/marts/customer_metrics.sql
SELECT
  customer_id,
  COUNT(*) as order_count,
  MAX(order_date) as last_order_date,
  DATEDIFF(CURRENT_DATE(), MAX(order_date)) as days_since_order
FROM {{ ref('stg_orders') }}
GROUP BY customer_id
```

---

## Troubleshooting

### Common Issues & Solutions

#### Issue: "Connection test failed"

**Cause**: Profile configuration or authentication issue

**Solution**:
```bash
# Debug connection
dbt debug --debug

# Check profile path
cat ~/.dbt/profiles.yml

# Verify Azure login
az account show

# Re-authenticate if needed
az login --use-device-code
```

#### Issue: "Lakehouse not found"

**Cause**: Incorrect workspace or lakehouse name in profiles.yml

**Solution**:
```bash
# List available lakehouses
python3 << 'EOF'
import requests
from azure.identity import AzureCliCredential

credential = AzureCliCredential()
token = credential.get_token("https://api.fabric.microsoft.com").token
headers = {"Authorization": f"Bearer {token}"}

# List workspaces
ws_resp = requests.get("https://api.fabric.microsoft.com/v1/workspaces", headers=headers)
for ws in ws_resp.json()["value"]:
    print(f"Workspace: {ws['displayName']} (ID: {ws['id']})")
    
    # List items in workspace
    items_resp = requests.get(f"https://api.fabric.microsoft.com/v1/workspaces/{ws['id']}/items", headers=headers)
    for item in items_resp.json()["value"]:
        if item["type"] == "Lakehouse":
            print(f"  └─ Lakehouse: {item['displayName']} (ID: {item['id']})")
EOF
```

#### Issue: "Schema does not exist"

**Cause**: Schema not created before dbt run

**Solution**:
```bash
# Create schema first (via Fabric notebook)
# CREATE SCHEMA IF NOT EXISTS staging;

# Then run dbt
dbt run
```

#### Issue: "dbt seed - permission denied"

**Cause**: Insufficient workspace permissions

**Solution**:
1. Verify workspace role: **Contributor** or higher
2. Check lakehouse permissions
3. If using service principal: add to workspace with Admin role
4. Retry: `dbt seed`

#### Issue: "Incremental model not updating"

**Cause**: Missing `unique_key` or logic error in dbt_where_clause

**Solution**:
```sql
-- Ensure your model has proper config
{{ config(
    materialized='incremental',
    unique_key='order_id',  # Required for merge strategy
    on_schema_change='fail'
) }}

-- And proper WHERE clause
{% if execute %}
  {% if not execute %}
    -- Full refresh mode
  {% else %}
    WHERE order_date >= (SELECT MAX(order_date) FROM {{ this }})
  {% endif %}
{% endif %}
```

---

## Next Steps

1. ✅ Verify lakehouse is schema-enabled
2. ✅ Install dbt-fabricspark adapter
3. ✅ Configure profiles.yml with workspace/lakehouse
4. ✅ Initialize dbt project
5. ✅ Load seed data
6. ✅ Run dbt models
7. ✅ Test models with dbt test
8. ✅ Deploy to production via Airflow/scheduler

For advanced workflows, see **dbt-lakehouse-models** skill for model development patterns.
