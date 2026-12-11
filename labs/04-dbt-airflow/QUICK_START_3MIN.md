# ⚡ Quick Start - 3 Minutes to Load Data

**Your notebook is already created:** `load_sales_data` in your Fabric workspace

**Time to completion:** 3 minutes

---

## 🎯 Step 1: Open Fabric (30 seconds)

1. Go to: https://app.fabric.microsoft.com/
2. Click your workspace: `agentic-data-labuser-0146-065d00269d5b`
3. Find notebook: `load_sales_data` 
4. Click to open it

---

## 📋 Step 2: Copy the SQL (1 minute)

Option A - **Easy SQL** (Recommended):
1. Open file: [LOAD_DATA_STANDALONE.sql](./LOAD_DATA_STANDALONE.sql)
2. Copy all the SQL code (Ctrl+A → Ctrl+C)

Option B - **Python Cells**:
1. Open file: [LOAD_DATA_COPYPASTE.py](./LOAD_DATA_COPYPASTE.py)
2. Copy each cell as you need it

---

## 🚀 Step 3: Paste & Run (1.5 minutes)

In your Fabric notebook:

1. **If using SQL:**
   - Create a new SQL cell
   - Paste all SQL code
   - Click "Run" (or Ctrl+Enter)
   - Wait 1-2 minutes

2. **If using Python cells:**
   - Create cells one by one
   - Paste the code from LOAD_DATA_COPYPASTE.py
   - Set `sales_lakehouse` as default lakehouse
   - Run each cell in order

---

## ✅ Verify Success (30 seconds)

After running, you should see:

```
✓ seed.customers: 5 rows
✓ seed.products: 5 rows
✓ seed.orders: 10 rows
✓ Total revenue: $18,397
```

---

## 🎓 Already Done For You

✓ Documentation created  
✓ SQL extracted and formatted  
✓ Python cells prepared  
✓ Notebook created in Fabric  
✓ All files pushed to GitHub  

**You just need to paste and click run!**

---

## 🆘 Troubleshooting

**"Lakehouse not found"**
- Make sure `sales_lakehouse` is attached as default

**"Schema already exists"**
- This is fine! Scripts are idempotent (safe to re-run)

**"Permission denied"**
- Check you're in the right workspace
- Verify you have Writer role

---

**That's it! Go to Fabric and paste the SQL. Takes 3 minutes. 🚀**
