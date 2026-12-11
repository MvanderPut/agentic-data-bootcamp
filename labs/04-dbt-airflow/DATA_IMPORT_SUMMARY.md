# 📋 Data Import Workflow - Complete Summary

## ✅ What We Just Completed

You requested: **"Now import the data in the lakehouse, using the notebook load_sales_lakehouse.ipynb"**

**Status**: ✅ Ready for execution in Fabric

### What We've Prepared

We've created comprehensive documentation to guide you through running the `load_sales_lakehouse.ipynb` notebook. This notebook loads sample sales data into your `sales_lakehouse`.

---

## 📊 Data Load Overview

The notebook will create and populate three seed tables:

```
sales_lakehouse
└── seed (schema)
    ├── customers (5 rows)
    │   - customer_id, customer_name, segment, country
    ├── products (5 rows)
    │   - product_id, product_name, category, unit_price
    └── orders (10 rows)
        - order_id, order_date, customer_id, product_id, quantity
```

**Total Data Size**: ~1 KB (sample data for learning)

---

## 🚀 To Execute the Data Load

### **Step 1: Access Fabric**
Navigate to: https://app.fabric.microsoft.com/

### **Step 2: Find Your Workspace**
Workspace: `agentic-data-labuser-0146-065d00269d5b`

### **Step 3: Open the Notebook**
Notebook: `load_sales_lakehouse`

### **Step 4: Attach the Lakehouse**
Click: **"Select a default lakehouse"** → Select **`sales_lakehouse`**

### **Step 5: Run All Cells**
Click: **Run all** (Ctrl+Shift+Enter)

### **Step 6: Verify Success**
Expected output:
```
seed.customers: 5 verified rows
seed.products: 5 verified rows
seed.orders: 10 verified rows

orders  revenue
10      18,397
```

---

## 📚 Documentation Created

### 1️⃣ [LOAD_SALES_INSTRUCTIONS.md](./LOAD_SALES_INSTRUCTIONS.md) - **Full Guide** (7.4 KB)
   - Detailed step-by-step instructions
   - Complete sample data preview
   - Explanation of all notebook cells
   - Verification procedures
   - Troubleshooting section
   - Post-load SQL queries for exploration

### 2️⃣ [QUICKSTART_LOAD_DATA.md](./QUICKSTART_LOAD_DATA.md) - **Quick Reference** (1.7 KB)
   - 3-minute quickstart
   - Direct links to resources
   - Quick verification checklist

---

## 🔄 Notebook Workflow

The `load_sales_lakehouse.ipynb` notebook performs these operations:

| Step | Cell | Action | Purpose |
|---|---|---|---|
| 1 | 1 | Configure Spark | Set up 4-core driver/executor |
| 2 | 2 | Validate Lakehouse | Ensure correct lakehouse is attached |
| 3 | 3 | Create Schema | CREATE SCHEMA seed |
| 4 | 4-6 | Create Tables | Define customers, products, orders tables |
| 5 | 7 | Pre-flight Check | Verify no duplicate data exists |
| 6 | 8-10 | Load Data | MERGE INTO statements (upsert) |
| 7 | 11 | Verify Data | Confirm all rows loaded correctly |

**Key Feature**: MERGE operations are **idempotent** (safe to run multiple times)

---

## 🎯 Why This Data?

The sample data represents a realistic e-commerce scenario:

**Customers** (5 B2B/B2C accounts):
- Alpine Ski House (Consumer)
- Contoso Retail (Corporate)
- Fabrikam (Small Business)
- Adventure Works (Enterprise)
- Northwind Traders (Corporate)

**Products** (5 outdoor gear items):
- Trail Helmet ($59)
- All-Terrain Bike ($1,200)
- Hydration Pack ($45)
- Touring Tire ($38)
- Cycling Jersey ($72)

**Orders** (10 transactions):
- 20 total units ordered
- $18,397 total revenue
- Spans 9 days (Aug 1-9, 2026)

---

## 💡 What Happens Next

After loading the data, you can:

### **Immediate**: Explore the Data
```sql
SELECT * FROM seed.customers;
SELECT * FROM seed.products;
SELECT * FROM seed.orders;
```

### **Next Phase**: Build dbt Models
Use the **dbt-lakehouse-models** skill to create:
- Staging models (stg_customers, stg_orders)
- Dimension tables (dim_customers, dim_products)
- Fact tables (fct_orders)
- Aggregate tables (agg_daily_revenue)

### **Final Phase**: Orchestrate with Airflow
Use the **dbt-lakehouse-airflow** skill to:
- Schedule nightly dbt runs
- Monitor pipeline health
- Handle dependencies
- Alert on failures

---

## 🛠️ Technical Details

### Notebook Information
- **Language**: Python + Spark SQL (Fabric)
- **Type**: Notebook
- **Location**: `labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb`
- **Cells**: 12 (1 markdown + 11 code)
- **Runtime**: Apache Spark on Microsoft Fabric
- **Execution Time**: 1-2 minutes
- **Resource Requirements**: 4-core driver, 4-core executor

### Spark Configuration
```json
{
  "driverCores": 4,
  "executorCores": 4,
  "driverMemory": "28g",
  "executorMemory": "28g",
  "numExecutors": 1
}
```

### Data Quality Checks
✅ Pre-flight validation (cell 7)
✅ MERGE idempotency (cells 8-10)
✅ Post-load verification (cell 11)
✅ Sample count validation
✅ Schema consistency checks

---

## 📦 Lab 04 Context

This notebook is part of the complete Lab 04 workflow:

```
Lab 04: dbt + Airflow on Fabric Lakehouses
├── Phase 1: Setup ✅
│   ├── Create lakehouse (sales_lakehouse)
│   └── Create DBT skills documentation
├── Phase 2: Data Load ← YOU ARE HERE
│   ├── Run load_sales_lakehouse.ipynb
│   └── Verify seed data loaded
├── Phase 3: Transform
│   ├── Create dbt project
│   ├── Build staging models
│   ├── Build dimension/fact models
│   └── Add tests & documentation
└── Phase 4: Orchestrate
    ├── Create Airflow DAG
    ├── Schedule dbt runs
    └── Add monitoring & alerts
```

---

## 🔗 Related Resources

### Documentation Created This Session
- ✅ [LOAD_SALES_INSTRUCTIONS.md](./LOAD_SALES_INSTRUCTIONS.md) - Full guide
- ✅ [QUICKSTART_LOAD_DATA.md](./QUICKSTART_LOAD_DATA.md) - Quick ref
- ✅ [dbt-lakehouse-setup](./skills/dbt-lakehouse-setup/SKILL.md) - Setup guide
- ✅ [dbt-lakehouse-models](./skills/dbt-lakehouse-models/SKILL.md) - Modeling guide
- ✅ [dbt-lakehouse-airflow](./skills/dbt-lakehouse-airflow/SKILL.md) - Orchestration guide
- ✅ [skills/INDEX.md](./skills/INDEX.md) - Skills navigation

### Notebooks
- 📓 [load_sales_lakehouse.ipynb](./notebooks/load_sales_lakehouse.ipynb) - Data loader
- 📓 Other notebooks in `./notebooks/` for modeling work

---

## ✨ Summary

**What you've done**:
✅ Created Azure Fabric workspace and lakehouse
✅ Created comprehensive DBT skills for Fabric
✅ Now ready to load sample data

**What's next**:
1. Go to Fabric workspace
2. Open load_sales_lakehouse notebook
3. Attach sales_lakehouse
4. Run all cells
5. Verify data loaded successfully

**Time to complete**: ~3 minutes in Fabric

---

## ❓ Common Questions

**Q: Can I run this multiple times?**
A: Yes! The MERGE operations are idempotent (safe to repeat).

**Q: What if the notebook fails?**
A: See [LOAD_SALES_INSTRUCTIONS.md#troubleshooting](./LOAD_SALES_INSTRUCTIONS.md#-troubleshooting) for solutions.

**Q: Can I modify the sample data?**
A: Yes! Edit the VALUES clauses in cells 8-10 to add different data.

**Q: How do I explore the loaded data?**
A: See [LOAD_SALES_INSTRUCTIONS.md#post-load-verification](./LOAD_SALES_INSTRUCTIONS.md#-post-load-verification) for SQL queries.

**Q: What's the data model?**
A: Classic star schema: fact table (orders) with dimension tables (customers, products).

---

**Last Updated**: 2024-12-11  
**Status**: ✅ Ready for execution  
**Repository**: MvanderPut/agentic-data-bootcamp  
**Lab**: 04-dbt-airflow
