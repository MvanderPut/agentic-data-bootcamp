# 🚀 Quick Start: Load Sales Data

## ⚡ 3-Minute Quickstart

**You are logged in to Azure via CLI.** ✅

### Next Steps:

1. **Go to Fabric**: https://app.fabric.microsoft.com/
2. **Find your workspace**: `agentic-data-labuser-0146-065d00269d5b`
3. **Open notebook**: `load_sales_lakehouse`
4. **Attach lakehouse**: Click "Select a default lakehouse" → Choose `sales_lakehouse`
5. **Run all**: Click **Run all** (Ctrl+Shift+Enter)
6. **Wait** for completion (1-2 minutes)
7. **Verify**: You should see:
   ```
   seed.customers: 5 verified rows
   seed.products: 5 verified rows
   seed.orders: 10 verified rows
   ```

---

## 📊 What Gets Loaded

| Table | Rows | Purpose |
|---|---|---|
| `seed.customers` | 5 | Customer dimension data |
| `seed.products` | 5 | Product dimension data |
| `seed.orders` | 10 | Transactional order data |

**Total Data Size**: ~1 KB (sample data)

---

## 🔗 Useful Links

- 📖 **Full Instructions**: [LOAD_SALES_INSTRUCTIONS.md](./LOAD_SALES_INSTRUCTIONS.md)
- 📚 **DBT Skills**: 
  - [dbt-lakehouse-setup](./skills/dbt-lakehouse-setup/SKILL.md)
  - [dbt-lakehouse-models](./skills/dbt-lakehouse-models/SKILL.md)
  - [dbt-lakehouse-airflow](./skills/dbt-lakehouse-airflow/SKILL.md)
- 📋 **Skills Index**: [skills/INDEX.md](./skills/INDEX.md)

---

## ✅ Verification

After the notebook runs successfully:

```bash
# Optional: Verify via CLI (requires Fabric Python SDK)
# This is for reference - Fabric CLI may not be installed

# View notebook status
az fabric notebook show \
  --workspace-name agentic-data-labuser-0146-065d00269d5b \
  --name load_sales_lakehouse
```

---

**Status**: Ready to run in Fabric ✅
**Idempotent**: Yes, safe to run multiple times 🔄
**Time to Complete**: ~1-2 minutes ⏱️
