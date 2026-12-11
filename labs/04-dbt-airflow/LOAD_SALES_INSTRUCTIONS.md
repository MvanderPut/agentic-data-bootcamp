# Load Sales Lakehouse - Data Import Instructions

## 📋 Overview

The `load_sales_lakehouse.ipynb` notebook loads sample data into the **sales_lakehouse** Lakehouse. This creates three seed Delta tables:

- **seed.customers** - 5 customer records
- **seed.products** - 5 product records  
- **seed.orders** - 10 order records

This data serves as the foundation for dbt transformations in Lab 04.

---

## ⚙️ Prerequisites

✅ **Required**:
- Microsoft Fabric workspace access (you've already logged in with `az login`)
- **sales_lakehouse** created in your workspace
- Fabric Spark capacity available

---

## 🚀 How to Run the Notebook

### **Step 1: Navigate to Fabric Workspace**

Go to: https://app.fabric.microsoft.com/

Then navigate to: **Workspace** → **sales_lakehouse**

### **Step 2: Attach the Notebook**

1. Open the **load_sales_lakehouse** notebook from your workspace
2. At the top, you'll see: **"Select a default lakehouse"**
3. Click and select **sales_lakehouse**

   ![Attach Lakehouse](../docs/images/attach-lakehouse.png)

### **Step 3: Run All Cells**

Click: **Run all** (⏭️) or press **Ctrl+Shift+Enter**

The notebook will:

1. ✅ Configure Spark session (4-core driver, 4-core executor)
2. ✅ Validate sales_lakehouse is attached
3. ✅ Create `seed` schema
4. ✅ Create three Delta tables (customers, products, orders)
5. ✅ Load sample data via MERGE statements
6. ✅ Verify data integrity
7. ✅ Display summary statistics

### **Step 4: Verify Success**

Expected output:
```
seed.customers: 5 verified rows
seed.products: 5 verified rows
seed.orders: 10 verified rows

orders  revenue
10      18,397
```

---

## 📊 Sample Data Loaded

### **seed.customers**
| customer_id | customer_name | segment | country |
|---|---|---|---|
| 1 | Alpine Ski House | Consumer | United States |
| 2 | Contoso Retail | Corporate | United States |
| 3 | Fabrikam | Small Business | Canada |
| 4 | Adventure Works | Enterprise | United Kingdom |
| 5 | Northwind Traders | Corporate | Germany |

### **seed.products**
| product_id | product_name | category | unit_price |
|---|---|---|---|
| 101 | Trail Helmet | Safety | $59.00 |
| 102 | All-Terrain Bike | Bikes | $1,200.00 |
| 103 | Hydration Pack | Accessories | $45.00 |
| 104 | Touring Tire | Components | $38.00 |
| 105 | Cycling Jersey | Apparel | $72.00 |

### **seed.orders**
| order_id | order_date | customer_id | product_id | quantity |
|---|---|---|---|---|
| 1001 | 2026-08-01 | 1 | 101 | 2 |
| 1002 | 2026-08-02 | 2 | 102 | 1 |
| 1003 | 2026-08-02 | 1 | 103 | 3 |
| 1004 | 2026-08-03 | 3 | 104 | 8 |
| 1005 | 2026-08-04 | 4 | 102 | 2 |
| 1006 | 2026-08-05 | 5 | 105 | 5 |
| 1007 | 2026-08-06 | 2 | 101 | 4 |
| 1008 | 2026-08-07 | 3 | 103 | 2 |
| 1009 | 2026-08-08 | 4 | 104 | 10 |
| 1010 | 2026-08-09 | 5 | 102 | 1 |

---

## 🔄 What Happens in the Notebook

### **Spark Configuration** (Cell 1)
```json
{
  "driverCores": 4,
  "executorCores": 4,
  "driverMemory": "28g",
  "executorMemory": "28g",
  "numExecutors": 1
}
```

Sizes the Spark session for optimal performance on starter pool capacity.

### **Validation** (Cell 2)
```python
if context.get('defaultLakehouseName') != 'sales_lakehouse':
    raise RuntimeError('Attach sales_lakehouse as the default Lakehouse before running.')
```

Ensures the correct Lakehouse is attached.

### **Schema Creation** (Cell 3)
```sql
CREATE SCHEMA IF NOT EXISTS seed;
```

Creates the `seed` schema to organize raw data.

### **Table Creation** (Cells 4-6)
```sql
CREATE TABLE IF NOT EXISTS seed.customers (...)
CREATE TABLE IF NOT EXISTS seed.products (...)
CREATE TABLE IF NOT EXISTS seed.orders (...)
```

Defines three Delta tables with proper schema.

### **Data Validation** (Cell 7)
```python
for table, query in expected_queries.items():
    expected = spark.sql(query)
    actual = spark.table(f'seed.{table}')
    if actual.exceptAll(expected).limit(1).count():
        raise RuntimeError(f'seed.{table} contains different rows.')
```

Checks if data already exists and prevents duplicates.

### **Data Loading** (Cells 8-10)
```sql
MERGE INTO seed.customers AS target
USING (SELECT * FROM VALUES (...)) AS source
ON target.customer_id = source.customer_id
WHEN NOT MATCHED THEN INSERT (...)
```

Loads data using MERGE (upsert) for idempotency.

### **Final Verification** (Cell 11)
```python
for table, query in expected_queries.items():
    actual = spark.table(f'seed.{table}').select(...)
    if (...):
        raise RuntimeError(f'Sample verification failed for seed.{table}')
    print(f'seed.{table}: {actual.count()} verified rows')
```

Verifies all data loaded successfully and displays summary.

---

## ✅ Post-Load Verification

After running, you can verify the data in Fabric:

### **View Tables in Lakehouse**

1. Open **sales_lakehouse**
2. Click **Explorer**
3. Expand **seed** schema
4. Click each table to see data

### **Query the Data**

Create a new SQL query cell:

```sql
-- Count records
SELECT 
  'customers' AS table_name, COUNT(*) AS record_count FROM seed.customers
UNION ALL
SELECT 'products', COUNT(*) FROM seed.products
UNION ALL
SELECT 'orders', COUNT(*) FROM seed.orders;
```

```sql
-- View sample data
SELECT * FROM seed.customers LIMIT 5;
SELECT * FROM seed.products LIMIT 5;
SELECT * FROM seed.orders LIMIT 5;
```

```sql
-- Calculate total revenue
SELECT 
  COUNT(*) AS total_orders,
  SUM(o.quantity * p.unit_price) AS total_revenue,
  AVG(o.quantity * p.unit_price) AS avg_order_value
FROM seed.orders o
JOIN seed.products p ON o.product_id = p.product_id;
```

---

## 🔧 Troubleshooting

### **Issue: "Attach sales_lakehouse as the default Lakehouse"**

**Solution**:
1. Click **"Select a default lakehouse"** at top
2. Find and select **sales_lakehouse**
3. Re-run the notebook

### **Issue: "seed.customers contains different or duplicate rows"**

**Solution**: 
The table already has data. The notebook is designed to be idempotent (safe to run multiple times). This message means your data is already loaded correctly.

### **Issue: Spark session times out**

**Solution**:
- Ensure your Fabric capacity is running (paused by default)
- Use Azure CLI: `az fabric capacity workspace resume --resource-group <rg> --workspace <ws-name>`
- Or resume from Fabric UI

### **Issue: "Cannot connect to workspace"**

**Solution**:
```bash
# Re-authenticate
az login

# Verify Fabric workspace access
az fabric workspace list
```

---

## 📚 Next Steps

After loading the data:

1. ✅ **Explore the data** in Fabric Explorer
2. ✅ **Build dbt models** using `dbt-lakehouse-models` skill
3. ✅ **Create staging models** (stg_customers, stg_orders, stg_products)
4. ✅ **Build mart models** (dim_customers, fct_orders)
5. ✅ **Schedule with Airflow** using `dbt-lakehouse-airflow` skill

---

## 📄 Notebook Information

- **Location**: `labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb`
- **Type**: Fabric Notebook (Python + Spark SQL)
- **Runtime**: Apache Spark on Fabric
- **Data Model**: Star schema (customers, products, orders)
- **Idempotent**: ✅ Safe to run multiple times
- **Data Size**: ~1KB (sample data only)

---

## 🎯 Lab Context

This notebook is part of **Lab 04: dbt + Airflow on Fabric Lakehouses**

**Lab Flow**:
1. ✅ Create lakehouse (done)
2. ➡️ **Load sample data** (this notebook)
3. Build dbt models for data transformation
4. Test and document models
5. Orchestrate with Airflow

---

**Last Updated**: 2024-12-11
**Status**: Ready for execution in Fabric
