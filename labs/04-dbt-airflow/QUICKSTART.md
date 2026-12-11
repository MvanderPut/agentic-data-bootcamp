# Lab 04: Quick Setup Reference

## 🚀 Fast Track: Create Your Lakehouse

Your workspace: `agentic-data-labuser-0146-065d00269d5b`

### Choose Your Method:

#### Option 1: **Bash/Shell** (Linux, macOS, WSL)
```bash
cd /workspaces/agentic-data-bootcamp/labs/04-dbt-airflow/scripts
./create-sales-lakehouse.sh "agentic-data-labuser-0146-065d00269d5b"
```

#### Option 2: **PowerShell** (Windows)
```powershell
cd C:\path\to\labs\04-dbt-airflow\scripts
.\create-sales-lakehouse.ps1 -WorkspaceName "agentic-data-labuser-0146-065d00269d5b"
```

#### Option 3: **Python** (Any Platform)
```bash
python3 /path/to/create_sales_lakehouse.py -w "agentic-data-labuser-0146-065d00269d5b"
```

## 📋 What Happens

✅ Script authenticates with Azure (device code flow)  
✅ Finds your workspace  
✅ Creates `sales_lakehouse` with schema support  
✅ Verifies successful creation  

## 🔐 Authentication

The script will prompt you to:
1. Visit https://microsoft.com/devicelogin
2. Enter the shown code
3. Sign in with your **lab account** (from MicroHack dashboard)
4. Grant permissions

## ✋ Manual Alternative (If Script Fails)

No problem! Create it manually in Fabric:

1. Go to https://app.fabric.microsoft.com
2. Select your workspace
3. **+ New** → **More options** → **Lakehouse**
4. Name: `sales_lakehouse`
5. ✅ Enable **Schema**
6. **Create**

## 📝 Next Steps After Creation

1. **Import notebook** → Download [load_sales_lakehouse.ipynb](../notebooks/load_sales_lakehouse.ipynb)
2. **Attach lakehouse** → Set as default in notebook
3. **Run notebook** → Creates seed tables
4. **Verify data:**
   - 5 customers ✓
   - 5 products ✓
   - 10 orders ✓
   - Revenue: 6423.00 ✓
5. **Continue Lab 04** → Follow steps 4-7 in [README.md](../README.md)

## 🆘 Troubleshooting

| Issue | Solution |
|-------|----------|
| **"Workspace not found"** | List workspaces: `fab list workspaces` |
| **"Not authenticated"** | Run: `az login --use-device-code` then `fab auth login --azure-cli` |
| **"Lakehouse already exists"** | That's fine! You're good to proceed. |
| **Script hangs** | It's waiting for browser auth. Open https://microsoft.com/devicelogin |

## 📚 Full Documentation

- **[SETUP.md](./SETUP.md)** - Complete setup guide with all details
- **[scripts/README.md](./scripts/README.md)** - Script-specific documentation
- **[README.md](../README.md)** - Full Lab 04 instructions

---

**Ready?** Pick your method above and run it! 🎯
