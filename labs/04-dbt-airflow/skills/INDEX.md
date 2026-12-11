# dbt Skills for Fabric Lakehouses

This directory contains comprehensive GitHub Copilot skills for working with dbt in Microsoft Fabric Lakehouses.

## Available Skills

### 1. **dbt-lakehouse-setup** 
📋 Getting Started with dbt in Fabric

**Description**: Initial setup and configuration for dbt projects targeting Fabric Lakehouses.

**Covers**:
- Installing dbt and dbt-fabric adapter
- Configuring dbt profiles for Fabric
- Setting up Lakehouse connections
- Project structure and initialization
- Authentication with Service Principals
- IDE configuration (VS Code)

**Use when**:
- Starting a new dbt project for Fabric
- Configuring dbt environment
- Setting up development vs production profiles
- Troubleshooting connection issues

**📂 Location**: `dbt-lakehouse-setup/SKILL.md`

---

### 2. **dbt-lakehouse-models**
🏗️ Developing Data Models & Testing

**Description**: Comprehensive guide to building, testing, and documenting dbt models in Lakehouses.

**Covers**:
- Model fundamentals and naming conventions
- Materialization strategies (table, view, incremental)
- Staging layer patterns (`stg_*` models)
- Mart layer patterns (`fct_*`, `dim_*` models)
- Sources and model dependencies
- Built-in and custom testing frameworks
- Model documentation (YAML)
- Performance optimization and indexing
- Debugging failed models
- Snapshots and advanced patterns

**Use when**:
- Creating or refactoring dbt models
- Building staging/mart layers
- Writing model tests
- Optimizing model performance
- Documenting data transformations
- Tracking dimension changes

**📂 Location**: `dbt-lakehouse-models/SKILL.md`

---

### 3. **dbt-lakehouse-airflow**
⚙️ Orchestrating with Apache Airflow

**Description**: Schedule and orchestrate dbt workflows using Apache Airflow for production pipelines.

**Covers**:
- Airflow basics and DAG design
- dbt operators (Bash, DbtTaskGroup, Deferred)
- DAG design patterns (linear, parallel, complex)
- Task dependencies and trigger rules
- Error handling and retry strategies
- Monitoring and logging
- Production deployment patterns
- Performance optimization
- Troubleshooting common issues

**Use when**:
- Scheduling dbt jobs in production
- Building complex data pipelines
- Implementing error recovery
- Monitoring pipeline health
- Optimizing resource allocation
- Deploying to Airflow/Kubernetes

**📂 Location**: `dbt-lakehouse-airflow/SKILL.md`

---

## Quick Start

### For New Users
1. Start with **dbt-lakehouse-setup** to configure your environment
2. Move to **dbt-lakehouse-models** to build your first models
3. Use **dbt-lakehouse-airflow** to schedule your jobs

### For Experienced dbt Users
Jump directly to the skill covering your current need:
- Building models? → **dbt-lakehouse-models**
- Production orchestration? → **dbt-lakehouse-airflow**
- Configuration issues? → **dbt-lakehouse-setup**

## Workflow Integration

These skills work together in a typical Fabric analytics workflow:

```
┌─────────────────────────────────────────────────────────────┐
│                   dbt-lakehouse-setup                       │
│         (Initialize, configure, authenticate)               │
└──────────────────────────┬──────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                 dbt-lakehouse-models                        │
│    (Build staging, marts, tests, documentation)            │
└──────────────────────────┬──────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│               dbt-lakehouse-airflow                         │
│  (Orchestrate daily/hourly runs, monitor, alert)           │
└─────────────────────────────────────────────────────────────┘
```

## Common Tasks by Skill

| Task | Skill |
|------|-------|
| Install dbt-fabric | setup |
| Connect to Lakehouse | setup |
| Create staging model | models |
| Build fact table | models |
| Write model tests | models |
| Document columns | models |
| Create Airflow DAG | airflow |
| Schedule daily job | airflow |
| Handle errors | airflow |
| Monitor pipeline | airflow |

## Resources

### Official Documentation
- **dbt Docs**: https://docs.getdbt.com
- **dbt-fabric**: https://github.com/microsoft/dbt-fabric
- **Apache Airflow**: https://airflow.apache.org/docs
- **Microsoft Fabric**: https://learn.microsoft.com/en-us/fabric

### Best Practices
- Use `stg_*` naming for staging models
- Use `fct_*` and `dim_*` for marts
- Always add tests to critical columns
- Document your models in YAML
- Run tests after every dbt run
- Use incremental models for large tables
- Monitor query performance regularly

## Examples & Templates

### Quick Template: Staging Model
```sql
-- models/staging/stg_<table_name>.sql

{{ config(
    materialized='table',
    schema='staging',
    tags=['daily']
) }}

WITH source as (
    SELECT * FROM {{ source('raw', 'raw_<table_name>') }}
)

SELECT * FROM source
```

### Quick Template: Airflow DAG
```python
from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime

with DAG('dbt_lakehouse_dag', start_date=datetime(2024, 1, 1)) as dag:
    dbt_run = BashOperator(
        task_id='dbt_run',
        bash_command='cd /path && dbt run'
    )
    dbt_test = BashOperator(
        task_id='dbt_test',
        bash_command='cd /path && dbt test'
    )
    dbt_run >> dbt_test
```

## Troubleshooting

### "Module not found" or "dbt not installed"
See: **dbt-lakehouse-setup** → Installation

### "Model failed to run"
See: **dbt-lakehouse-models** → Debugging & Monitoring

### "Task timeout in Airflow"
See: **dbt-lakehouse-airflow** → Troubleshooting

### "Connection to Fabric failed"
See: **dbt-lakehouse-setup** → Configuration

## Contributing

Skills are maintained in this repository. To suggest improvements:
1. Open an issue in the main repository
2. Include skill name and section
3. Describe the gap or improvement

## Related Skills

- **fabric-lakehouse-basics**: General Lakehouse concepts
- **spark-sql-optimization**: Query performance tuning
- **python-data-engineering**: Python for data pipelines

---

**Last Updated**: 2024-12-11

For more information, visit the [main repository](https://github.com/MvanderPut/agentic-data-bootcamp) or consult individual skill files.
