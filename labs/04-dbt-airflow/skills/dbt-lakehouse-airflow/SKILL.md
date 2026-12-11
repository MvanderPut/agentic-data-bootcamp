---
name: dbt-lakehouse-airflow
description: >
  Orchestrate dbt workflows in Apache Airflow for Fabric Lakehouses. Covers DAG design,
  dbt operators (BashOperator, DbtTaskGroup, DbtDeferredOperator), dependency management,
  error handling, monitoring, logging, and production deployment patterns.
  Use for: scheduling dbt jobs, building Airflow DAGs with dbt, error recovery,
  monitoring pipeline health, optimizing dbt execution, integrating with Fabric.
---

# dbt + Apache Airflow for Lakehouse Orchestration

## Table of Contents

1. [Airflow Basics](#airflow-basics)
2. [dbt Operators](#dbt-operators)
3. [DAG Design Patterns](#dag-design-patterns)
4. [Task Dependencies](#task-dependencies)
5. [Error Handling](#error-handling)
6. [Monitoring & Logging](#monitoring--logging)
7. [Production Deployment](#production-deployment)
8. [Performance Optimization](#performance-optimization)
9. [Troubleshooting](#troubleshooting)

---

## Airflow Basics

### Airflow Architecture

```
Scheduler (runs tasks)
     ↓
  DAG
     ↓
  Tasks (dbt jobs, Python, SQL)
     ↓
  Executor (run tasks in parallel)
     ↓
  Metadata DB (logs, state)
```

### What is a DAG?

A DAG (Directed Acyclic Graph) defines:
- **What**: Tasks (dbt run, tests, Python functions)
- **When**: Schedule (daily, hourly, on-demand)
- **How**: Dependencies (task A → task B)

### Minimal Airflow Setup

```python
# dags/dbt_lakehouse_dag.py

from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.bash import BashOperator

default_args = {
    'owner': 'analytics',
    'retries': 2,
    'retry_delay': timedelta(minutes=5),
}

with DAG(
    'dbt_lakehouse_daily',
    default_args=default_args,
    description='Daily dbt pipeline',
    schedule_interval='0 2 * * *',  # 2 AM UTC daily
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=['dbt', 'lakehouse'],
) as dag:

    run_dbt = BashOperator(
        task_id='dbt_run',
        bash_command='cd /path/to/dbt_project && dbt run',
    )

    test_dbt = BashOperator(
        task_id='dbt_test',
        bash_command='cd /path/to/dbt_project && dbt test',
    )

    run_dbt >> test_dbt  # Run after dbt_run
```

---

## dbt Operators

### 1. BashOperator (Simple)

**Use when**: Running dbt commands, want full control, debugging

```python
from airflow.operators.bash import BashOperator

dbt_run = BashOperator(
    task_id='dbt_run',
    bash_command='''
    cd /path/to/dbt_project && \
    dbt run \
      --profiles-dir ~/.dbt \
      --select staging+ \
      --threads 4
    ''',
    env={
        'DBT_PROFILES_DIR': '/home/airflow/.dbt',
        'FABRIC_SERVER': 'your-workspace.fabric.microsoft.com',
    }
)
```

### 2. DbtTaskGroup (Recommended)

**Use when**: Complex dbt workflows, want automatic DAG generation, prefer native dbt integration

**Requires**: `dbt-core`, `apache-airflow-providers-dbt`

```python
from airflow.decorators import dag
from airflow.operators.bash import BashOperator
from pendulum import datetime

@dag(
    dag_id='dbt_lakehouse_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
    tags=['dbt'],
)
def dbt_dag():
    # Pre-tasks
    setup = BashOperator(
        task_id='setup',
        bash_command='echo "Starting dbt pipeline"'
    )

    # dbt tasks
    from airflow_dbt_python.operators.dbt import DbtTaskGroup

    dbt_tasks = DbtTaskGroup(
        group_id='dbt',
        project_dir='/path/to/dbt_project',
        profiles_dir='/home/airflow/.dbt',
        profile='fabric',
        target='dev',
        select=['staging+', 'marts'],
        exclude=['staging.test_*'],
        dbt_args=['--threads', '4'],
    )

    # Post-tasks
    notify_success = BashOperator(
        task_id='notify_success',
        bash_command='echo "Pipeline completed"',
        trigger_rule='all_success'
    )

    setup >> dbt_tasks >> notify_success

dag_instance = dbt_dag()
```

### 3. DbtRun Operator

**Modern Airflow dbt integration** (airflow-dbt-python)

```python
from airflow_dbt_python.operators.dbt import DbtRunOperator, DbtTestOperator
from airflow.decorators import dag
from pendulum import datetime

@dag(
    dag_id='dbt_modern_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
)
def modern_dbt_dag():
    
    dbt_run = DbtRunOperator(
        task_id='dbt_run',
        project_dir='/path/to/dbt_project',
        profiles_dir='/home/airflow/.dbt',
        profile='fabric',
        target='prod',
        select=['staging+', 'marts'],
        exclude=['*.test_*'],
        dbt_args=[
            '--threads', '4',
            '--full-refresh',  # Optional: full refresh
        ]
    )

    dbt_test = DbtTestOperator(
        task_id='dbt_test',
        project_dir='/path/to/dbt_project',
        profiles_dir='/home/airflow/.dbt',
        profile='fabric',
        target='prod',
        select=['staging+', 'marts'],
    )

    dbt_run >> dbt_test

dbt_dag = modern_dbt_dag()
```

### 4. DbtDeferredOperator (Deferred Execution)

**Use when**: Running expensive dbt jobs with async execution, want to free up workers

```python
from airflow.decorators import dag, task
from airflow_dbt_python.operators.dbt import DbtDeferredOperator
from pendulum import datetime

@dag(
    dag_id='dbt_deferred_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
)
def deferred_dbt_dag():

    dbt_run = DbtDeferredOperator(
        task_id='dbt_run_deferred',
        project_dir='/path/to/dbt_project',
        profiles_dir='/home/airflow/.dbt',
        profile='fabric',
        target='prod',
        select=['marts'],
        poll_interval=30,  # Check status every 30s
        poke_interval=10,  # Sleep 10s between checks
    )

dag_instance = deferred_dbt_dag()
```

---

## DAG Design Patterns

### Pattern 1: Simple Linear DAG

```python
from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime

with DAG(
    'simple_dbt_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
) as dag:

    setup = BashOperator(
        task_id='setup',
        bash_command='echo "Starting"'
    )

    dbt_run = BashOperator(
        task_id='dbt_run',
        bash_command='cd /path && dbt run'
    )

    dbt_test = BashOperator(
        task_id='dbt_test',
        bash_command='cd /path && dbt test'
    )

    cleanup = BashOperator(
        task_id='cleanup',
        bash_command='echo "Done"'
    )

    setup >> dbt_run >> dbt_test >> cleanup
```

**DAG Flow**:
```
setup → dbt_run → dbt_test → cleanup
```

### Pattern 2: Parallel Staging Models

```python
from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime

with DAG(
    'parallel_staging_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
) as dag:

    setup = BashOperator(task_id='setup', bash_command='echo "Start"')

    # Run staging models in parallel
    stg_customers = BashOperator(
        task_id='dbt_run_stg_customers',
        bash_command='cd /path && dbt run --select stg_customers'
    )

    stg_orders = BashOperator(
        task_id='dbt_run_stg_orders',
        bash_command='cd /path && dbt run --select stg_orders'
    )

    stg_products = BashOperator(
        task_id='dbt_run_stg_products',
        bash_command='cd /path && dbt run --select stg_products'
    )

    # Test staging in parallel
    test_staging = BashOperator(
        task_id='dbt_test_staging',
        bash_command='cd /path && dbt test --select staging+'
    )

    # Build marts after staging done
    build_marts = BashOperator(
        task_id='dbt_run_marts',
        bash_command='cd /path && dbt run --select marts'
    )

    setup >> [stg_customers, stg_orders, stg_products]
    [stg_customers, stg_orders, stg_products] >> test_staging
    test_staging >> build_marts
```

**DAG Flow**:
```
        ┌─→ stg_customers ─┐
setup ─→├─→ stg_orders ─────┼─→ test_staging → build_marts
        └─→ stg_products ─┘
```

### Pattern 3: Modular DAG with Dependencies

```python
from airflow.decorators import dag, task
from airflow.operators.bash import BashOperator
from pendulum import datetime

@dag(
    dag_id='modular_dbt_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
)
def modular_dag():

    @task
    def pre_dbt_checks():
        return {'status': 'ready'}

    @task
    def run_staging(config):
        cmd = 'cd /path && dbt run --select staging'
        return f"Executed: {cmd}"

    @task
    def run_marts(config):
        cmd = 'cd /path && dbt run --select marts'
        return f"Executed: {cmd}"

    @task
    def run_tests(config):
        cmd = 'cd /path && dbt test'
        return f"Executed: {cmd}"

    @task
    def notify_completion(staging_result, marts_result, tests_result):
        return f"Pipeline complete: {staging_result}, {marts_result}, {tests_result}"

    config = pre_dbt_checks()
    staging = run_staging(config)
    marts = run_marts(config)
    tests = run_tests(config)
    notify = notify_completion(staging, marts, tests)

dag_instance = modular_dag()
```

---

## Task Dependencies

### Linear Dependencies

```python
task_a >> task_b >> task_c

# Same as:
task_b.set_upstream(task_a)
task_c.set_upstream(task_b)
```

### Fan-out (One to Many)

```python
task_a >> [task_b, task_c, task_d]

# task_b, task_c, task_d all depend on task_a
```

### Fan-in (Many to One)

```python
[task_a, task_b, task_c] >> task_d

# task_d depends on all of task_a, task_b, task_c
```

### Diamond (Complex)

```python
task_a >> [task_b, task_c] >> task_d

# Both task_b and task_c depend on task_a
# task_d depends on both task_b and task_c
```

### Trigger Rules

```python
from airflow.utils.trigger_rule import TriggerRule

BashOperator(
    task_id='task_name',
    bash_command='echo "task"',
    trigger_rule=TriggerRule.ALL_SUCCESS,  # Default: all deps success
)

BashOperator(
    task_id='error_handler',
    bash_command='echo "handling error"',
    trigger_rule=TriggerRule.ONE_FAILED,  # Run if any dep fails
)

BashOperator(
    task_id='final_step',
    bash_command='echo "done"',
    trigger_rule=TriggerRule.ALL_DONE,  # Run regardless of status
)
```

---

## Error Handling

### Retry Strategy

```python
from airflow.operators.bash import BashOperator
from datetime import timedelta

BashOperator(
    task_id='dbt_run_with_retry',
    bash_command='cd /path && dbt run',
    retries=3,  # Retry up to 3 times
    retry_delay=timedelta(minutes=5),  # Wait 5 mins between retries
    pool_slots=1,  # Limit concurrent runs
)
```

### Error Callbacks

```python
from airflow.operators.bash import BashOperator

def on_failure_callback(context):
    print(f"Task {context['task'].task_id} failed")
    print(f"Exception: {context['exception']}")
    # Send alert, log, etc.

dbt_run = BashOperator(
    task_id='dbt_run',
    bash_command='cd /path && dbt run',
    on_failure_callback=on_failure_callback,
    on_retry_callback=lambda context: print("Retrying..."),
    on_success_callback=lambda context: print("Success!"),
)
```

### Conditional Branching

```python
from airflow.decorators import dag, task
from airflow.operators.bash import BashOperator
from airflow.operators.dummy import DummyOperator
from pendulum import datetime

@dag(
    dag_id='conditional_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
)
def conditional_dag():

    @task.branch
    def check_data_freshness():
        # Check if source data updated
        # Return task_id based on condition
        if data_is_fresh():
            return 'dbt_run_full_refresh'
        else:
            return 'dbt_run_incremental'

    dbt_full = BashOperator(
        task_id='dbt_run_full_refresh',
        bash_command='cd /path && dbt run --full-refresh'
    )

    dbt_incremental = BashOperator(
        task_id='dbt_run_incremental',
        bash_command='cd /path && dbt run'
    )

    done = DummyOperator(task_id='done', trigger_rule='none_failed')

    check = check_data_freshness()
    check >> [dbt_full, dbt_incremental] >> done

dag_instance = conditional_dag()
```

---

## Monitoring & Logging

### Enable dbt Logging

```python
from airflow.operators.bash import BashOperator

BashOperator(
    task_id='dbt_run_debug',
    bash_command='''
    cd /path/to/dbt_project && \
    dbt run \
      --debug \
      --log-cache-events \
      --write-json target/run_results.json
    ''',
)
```

### Parse dbt Artifacts

```python
from airflow.decorators import dag, task
from pathlib import Path
import json
from pendulum import datetime

@dag(
    dag_id='parse_dbt_artifacts_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
    catchup=False,
)
def artifact_dag():

    @task
    def parse_run_results():
        run_results_path = Path('/path/to/dbt_project/target/run_results.json')
        with open(run_results_path) as f:
            results = json.load(f)
        
        total_nodes = len(results['results'])
        failed_nodes = sum(1 for r in results['results'] if r['status'] == 'error')
        
        return {
            'total': total_nodes,
            'failed': failed_nodes,
            'success': total_nodes - failed_nodes
        }

    @task
    def notify_results(stats):
        print(f"dbt Results: {stats['success']} success, {stats['failed']} failed")

    stats = parse_run_results()
    notify_results(stats)

dag_instance = artifact_dag()
```

### Monitor Model Performance

```python
from airflow.decorators import task
from airflow.operators.bash import BashOperator

@task
def check_model_runtime():
    """Check if models are running faster than expected"""
    # Query Lakehouse catalog table
    sql = """
    SELECT
      model_name,
      execution_time_seconds,
      row_count
    FROM analytics.dbt_model_stats
    WHERE execution_date = CURRENT_DATE()
      AND execution_time_seconds > 300  -- Longer than 5 mins
    """
    
    # Run query and alert if slow models found
    # Can integrate with monitoring tools
    pass
```

---

## Production Deployment

### Environment Configuration

```yaml
# /home/airflow/dbt_project/profiles.yml

fabric:
  target: prod
  outputs:
    dev:
      type: fabric
      server: 'your-workspace.fabric.microsoft.com'
      database: 'lakehouse_db'
      workspace_id: '12345'
      tenant_id: 'your-tenant-id'
      account_id: 'your-service-principal-id'
      account_password: '{{ env_var("FABRIC_SP_SECRET") }}'
    
    prod:
      type: fabric
      server: 'your-workspace.fabric.microsoft.com'
      database: 'lakehouse_prod'
      workspace_id: '12345'
      tenant_id: 'your-tenant-id'
      account_id: 'your-service-principal-id'
      account_password: '{{ env_var("FABRIC_SP_SECRET") }}'
      threads: 8
      timeout_seconds: 300
```

### Airflow Configuration

```ini
# airflow.cfg

[core]
dags_folder = /home/airflow/dags
base_log_folder = /var/log/airflow
executor = LocalExecutor
sql_alchemy_conn = postgresql+psycopg2://user:password@localhost:5432/airflow

[scheduler]
catchup_by_default = False
max_active_runs_per_dag = 2

[webserver]
rbac = True

[email]
email_backend = airflow.providers.smtp.utils.smtplib.send_email_smtp
smtp_host = your-smtp-host
smtp_port = 587
smtp_user = your-email
smtp_password = {{ env_var("SMTP_PASSWORD") }}
smtp_mail_from = airflow@example.com
```

### Docker Deployment

```dockerfile
# Dockerfile

FROM apache/airflow:2.6.3-python3.11

RUN pip install \
    dbt-core==1.5.0 \
    dbt-fabric==1.5.0 \
    apache-airflow-providers-dbt==0.2.0

COPY ./dags /opt/airflow/dags
COPY ./dbt_project /opt/airflow/dbt_project
COPY ./profiles.yml /home/airflow/.dbt/profiles.yml

ENV AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql+psycopg2://airflow:airflow@postgres:5432/airflow
ENV AIRFLOW__CORE__EXECUTOR=LocalExecutor
ENV AIRFLOW__CORE__LOAD_EXAMPLES=False
```

---

## Performance Optimization

### Parallelization

```python
from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime

with DAG('optimized_dag', start_date=datetime(2024, 1, 1)) as dag:
    
    models = ['customers', 'orders', 'products', 'invoices']
    
    # Create parallel tasks for each model
    staging_tasks = [
        BashOperator(
            task_id=f'stg_{model}',
            bash_command=f'cd /path && dbt run --select stg_{model}',
            pool_slots=1,
        )
        for model in models
    ]
    
    test_all = BashOperator(
        task_id='dbt_test',
        bash_command='cd /path && dbt test'
    )
    
    # All staging tasks in parallel, then test
    staging_tasks >> test_all
```

### Resource Allocation

```python
from airflow.operators.bash import BashOperator

BashOperator(
    task_id='dbt_run_heavy',
    bash_command='cd /path && dbt run --threads 8',
    pool='dbt_pool',  # Limit concurrent tasks
    pool_slots=2,
    trigger_rule='all_done',
)
```

### Incremental Only in Production

```python
from airflow.decorators import dag
from airflow.operators.bash import BashOperator
from datetime import datetime

@dag(
    dag_id='incremental_prod_dag',
    start_date=datetime(2024, 1, 1),
    schedule_interval='0 2 * * *',
)
def incremental_dag():
    
    # Only run incremental in prod, full refresh on weekends
    import calendar
    if calendar.day_name[datetime.now().weekday()] == 'Sunday':
        refresh_flag = '--full-refresh'
    else:
        refresh_flag = ''
    
    dbt_run = BashOperator(
        task_id='dbt_run',
        bash_command=f'cd /path && dbt run {refresh_flag}'
    )

dag_instance = incremental_dag()
```

---

## Troubleshooting

### Common Issues

#### Issue: "dbt profile not found"

```bash
# Check profile location
ls -la ~/.dbt/profiles.yml

# Set in DAG
os.environ['DBT_PROFILES_DIR'] = '/home/airflow/.dbt'
```

#### Issue: "Task timeout"

```python
BashOperator(
    task_id='long_running_dbt',
    bash_command='cd /path && dbt run',
    execution_timeout=timedelta(hours=2),  # Allow 2 hours
    sla=timedelta(hours=3),  # Alert if not done in 3 hours
)
```

#### Issue: "Memory exhaustion"

```python
# Use incremental models
BashOperator(
    task_id='dbt_run_incremental',
    bash_command='cd /path && dbt run --select state:modified+ --dbt-args="--threads 2"',
)

# Or use smaller task groups
BashOperator(
    task_id='dbt_run_subset',
    bash_command='cd /path && dbt run --select tag:daily',
    pool_slots=1,
)
```

#### Issue: "dbt Command not found"

```python
# Use full path
BashOperator(
    task_id='dbt_run',
    bash_command='source ~/.venv/bin/activate && cd /path && dbt run',
)

# Or use virtual env
BashOperator(
    task_id='dbt_run_venv',
    bash_command='/home/airflow/venv/bin/dbt run',
)
```

### Debugging DAG

```bash
# Test DAG syntax
airflow dags list
airflow dags validate /path/to/dag.py

# Trigger DAG manually
airflow dags trigger -e 2024-01-01 my_dag

# View task logs
airflow tasks logs -e 2024-01-01 -t task_name my_dag

# Test individual operator
airflow tasks test my_dag task_name 2024-01-01
```

---

## Next Steps

1. ✅ Create basic DAG with dbt run + test
2. ✅ Add error handling and retries
3. ✅ Optimize with parallel tasks
4. ✅ Add monitoring and alerting
5. ✅ Deploy to production
6. ✅ Monitor DAG performance regularly

For more patterns, see dbt + Airflow best practices in the official documentation.
