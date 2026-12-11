# Create Sales Lakehouse Script

This folder contains scripts to create the `sales_lakehouse` in your Fabric workspace for Lab 04.

## Prerequisites

- Fabric CLI installed: `pip install fabric-cli`
- Azure CLI installed: `brew install azure-cli` (macOS) or download from https://learn.microsoft.com/cli/azure/install-azure-cli
- Access to a Fabric workspace with Contributor role or higher

## Quick Start

### Option 1: Bash Script (Linux/macOS or WSL on Windows)

```bash
cd /path/to/agentic-data-bootcamp/labs/04-dbt-airflow/scripts
./create-sales-lakehouse.sh "agentic-data-labuser-0146-065d00269d5b"
```

Replace `"agentic-data-labuser-0146-065d00269d5b"` with your actual workspace name.

### Option 2: PowerShell Script (Windows)

```powershell
cd C:\path\to\agentic-data-bootcamp\labs\04-dbt-airflow\scripts
.\create-sales-lakehouse.ps1 -WorkspaceName "agentic-data-labuser-0146-065d00269d5b"
```

### Option 3: Python Script (All Platforms)

```bash
python3 scripts/create_sales_lakehouse.py -w "agentic-data-labuser-0146-065d00269d5b"
```

## What These Scripts Do

1. **Authenticate** with Azure and Fabric using your lab account
2. **Find your workspace** by display name
3. **Create a schema-enabled lakehouse** named `sales_lakehouse`
4. **Verify** the lakehouse was created successfully

## Authentication Flow

When you run the script, you'll be prompted to:

1. Sign in with Azure Device Code login (opens a browser window)
2. Enter the code at https://microsoft.com/devicelogin
3. Sign in with your lab account (from your MicroHack dashboard)

The script then uses these credentials to authenticate with Fabric and create the lakehouse.

## Troubleshooting

### "Workspace not found"

Make sure you're using the exact workspace name from your MicroHack dashboard. It typically looks like:
```
agentic-data-labuser-XXXX-YYYYYYYYYYYY
```

You can list your workspaces with:
```bash
fab list workspaces
```

### "Not logged in to Fabric"

Manually authenticate first:
```bash
az login --use-device-code
fab auth login --azure-cli
```

Then run the script again.

### "Lakehouse already exists"

That's fine! The script checks if the lakehouse already exists and reports success either way.

## Manual Alternative

If the scripts don't work, you can create the lakehouse manually in Fabric:

1. Go to https://app.fabric.microsoft.com
2. Select your workspace (from the MicroHack dashboard)
3. Click **+ New** > **More options** > **Lakehouse**
4. Name it: `sales_lakehouse`
5. Enable **Schema** (required for dbt)
6. Click **Create**

Then continue with Lab 04 step 2: import the `load_sales_lakehouse.ipynb` notebook.

## Next Steps

After the lakehouse is created:

1. Import the [load_sales_lakehouse.ipynb](../notebooks/load_sales_lakehouse.ipynb) notebook into Fabric
2. Attach `sales_lakehouse` as the **default Lakehouse**
3. Run the notebook to load the seed tables (`seed.customers`, `seed.products`, `seed.orders`)
4. Confirm the results:
   - **5 customers**
   - **5 products**
   - **10 orders**
   - **Total revenue: 6423.00**

See the [Lab 04 README](../README.md) for the complete lab steps.
