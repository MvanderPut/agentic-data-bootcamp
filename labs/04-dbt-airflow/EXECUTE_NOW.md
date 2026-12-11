# 🚀 Execute Data Load NOW - Three Easy Options

You have **three ways** to load the data. Pick one based on how you want to work:

---

## ⚡ Option 1: Use the Original Notebook (Recommended)

**Best for:** Most users  
**Time:** 2 minutes  

1. Go to: https://app.fabric.microsoft.com/
2. Find workspace: `agentic-data-labuser-0146-065d00269d5b`
3. Open notebook: `load_sales_lakehouse.ipynb`
4. Set default lakehouse: Select `sales_lakehouse`
5. Run notebook: Press `Ctrl+Shift+Enter` or click **Run all**
6. Done! ✓

**What you should see:**
- "5 verified rows" for each table (customers, products, orders)
- Final message: Total revenue = $18,397

---

## 📄 Option 2: Run SQL Script (New!)

**Best for:** SQL enthusiasts who prefer SQL editor  
**Time:** 3 minutes

1. Open: [LOAD_DATA_STANDALONE.sql](./LOAD_DATA_STANDALONE.sql)
2. Copy all the SQL code
3. In Fabric:
   - Create new SQL query
   - Paste the code
   - Run it step by step (or select all and run)
4. Done! ✓

**File location:** `labs/04-dbt-airflow/LOAD_DATA_STANDALONE.sql`

---

## 🐍 Option 3: Copy-Paste Python Cells (New!)

**Best for:** Creating a new notebook with explicit steps  
**Time:** 5 minutes

1. Open: [LOAD_DATA_COPYPASTE.py](./LOAD_DATA_COPYPASTE.py)
2. In Fabric, create a **new notebook**
3. Copy each cell from the file
4. Paste into Fabric notebook cells (one per cell)
5. Run each cell in order
6. Done! ✓

**File location:** `labs/04-dbt-airflow/LOAD_DATA_COPYPASTE.py`

---

## 🎯 Quick Reference

| What | Option 1 | Option 2 | Option 3 |
|------|----------|----------|----------|
| Quickest | ✅ | - | - |
| Most control | - | ✅ | ✅ |
| Fewest steps | ✅ | - | - |
| SQL-focused | - | ✅ | - |
| New notebook | - | - | ✅ |
| Time | 2 min | 3 min | 5 min |

---

## ✅ Verify It Worked

After running (any option), execute this in a SQL cell:

```sql
-- Check all three tables
SELECT 'customers' as table_name, COUNT(*) as rows FROM seed.customers
UNION ALL
SELECT 'products' as table_name, COUNT(*) as rows FROM seed.products
UNION ALL
SELECT 'orders' as table_name, COUNT(*) as rows FROM seed.orders;

-- Check total revenue
SELECT SUM(p.price * o.quantity) as total_revenue
FROM seed.orders o
JOIN seed.products p ON o.product_id = p.product_id;
```

**Expected results:**
- customers: 5 rows
- products: 5 rows
- orders: 10 rows
- Total revenue: $18,397

---

## 🆘 Troubleshooting

**"Lakehouse not found"**
- Make sure `sales_lakehouse` is attached to your workspace
- In Fabric, go to workspace → verify lakehouse exists

**"Schema already exists"**
- This is fine! The script uses `CREATE SCHEMA IF NOT EXISTS`
- Safe to re-run multiple times

**"Permission denied"**
- Verify you're logged into Fabric with the right account
- Check workspace permissions

**Still stuck?**
- See [LOAD_SALES_INSTRUCTIONS.md](./LOAD_SALES_INSTRUCTIONS.md) for detailed troubleshooting
- See [DOCUMENTATION_INDEX.md](./DOCUMENTATION_INDEX.md) for more help

---

## 📊 What Gets Loaded

**Database:** sales_lakehouse  
**Schema:** seed  

Three Delta tables with sample data:

```
seed.customers (5 rows)
├─ Alpine Ski House
├─ Contoso Retail
├─ Fabrikam
├─ Adventure Works
└─ Northwind Traders

seed.products (5 rows)
├─ Trail Helmet ($59)
├─ All-Terrain Bike ($1,200)
├─ Hydration Pack ($45)
├─ Touring Tire ($38)
└─ Cycling Jersey ($72)

seed.orders (10 rows)
├─ 20 total items
├─ $18,397 total revenue
└─ Date range: Aug 1-9, 2026
```

---

## 🎓 After Data Loads

Next steps in Lab 04:

1. **Transform** (Phase 3): Use dbt to build staging models
2. **Orchestrate** (Phase 4): Schedule with Airflow
3. **Document**: Read [README.md](./README.md) for full workflow

---

**Choose your option above and get started! ⬆️**
