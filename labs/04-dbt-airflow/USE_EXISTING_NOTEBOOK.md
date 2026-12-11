# Use Existing Notebook: load_sales_lakehouse.ipynb

Your notebook **load_sales_lakehouse.ipynb** already exists in this repository and contains all the data loading code.

## ⚡ Quick Path (3 minutes)

### Option 1: Upload via Fabric UI (Recommended)

1. **Go to Fabric:** https://app.fabric.microsoft.com/
2. **Click your workspace:** `agentic-data-labuser-0146-065d00269d5b`
3. **New → Import notebook**
4. **Select file:** From repo → `labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb`
5. **Click Import**
6. **Open the notebook** and click **Run All** (or Ctrl+Shift+Enter)

### Option 2: Manual Copy-Paste (If import doesn't work)

1. **Go to Fabric:** https://app.fabric.microsoft.com/
2. **Create → Blank notebook** (call it `load_sales_lakehouse`)
3. **Open file:** `labs/04-dbt-airflow/notebooks/load_sales_lakehouse.ipynb`
4. **Copy all cells** to the new notebook
5. **Click Run All**

---

## ✅ What Gets Loaded

- **seed.customers**: 5 rows
- **seed.products**: 5 rows  
- **seed.orders**: 10 rows
- **Total revenue**: $18,397

---

## 🎯 Why Manual?

The Fabric REST API does **not** support:
- Injecting notebook content programmatically
- Executing notebooks from outside Fabric
- Uploading/importing .ipynb files via API

This is a **platform limitation**, not a workaround issue. Microsoft Fabric only supports these operations through its UI.

---

**That's it! Go to Fabric, import the notebook, run it. Takes 3 minutes. 🚀**
