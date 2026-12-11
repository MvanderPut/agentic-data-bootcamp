# Lab 04: Sales Lakehouse Setup Guide

## Overview

This guide walks you through creating and configuring the `sales_lakehouse` for Lab 04: Sales pipeline with dbt and Airflow.

## Automated Setup

We've created three automated scripts to help you set up the lakehouse. Choose the one that works best for your environment.

### Method 1: Bash/Shell Script (Recommended for Linux, macOS, WSL)

```bash
cd /workspaces/agentic-data-bootcamp/labs/04-dbt-airflow/scripts
./create-sales-lakehouse.sh "agentic-data-labuser-0146-065d00269d5b"
```

**What it does:**
- Authenticates with Azure CLI using device code flow
- Authenticates with Fabric CLI
- Finds your workspace by name
- Creates a schema-enabled lakehouse named `sales_lakehouse`
- Verifies the creation was successful

### Method 2: PowerShell Script (For Windows)

```powershell
cd C:\path\to\agentic-data-bootcamp\labs\04-dbt-airflow\scripts
.\create-sales-lakehouse.ps1 -WorkspaceName "agentic-data-labuser-0146-065d00269d5b"
```

### Method 3: Python Script (All Platforms)

```bash
python3 /workspaces/agentic-data-bootcamp/labs/04-dbt-airflow/scripts/create_sales_lakehouse.py \
    -w "agentic-data-labuser-0146-065d00269d5b"
```

## Prerequisites

Before running any script, ensure you have:

1. **Fabric CLI** installed:
   ```bash
   pip install fabric-cli
   ```

2. **Azure CLI** installed:
   - macOS: `brew install azure-cli`
   - Windows: Download from https://aka.ms/GetAzureCli
   - Linux: https://learn.microsoft.com/cli/azure/install-azure-cli

3. **Your workspace name** from your MicroHack dashboard (looks like `agentic-data-labuser-XXXX-YYYYYYYYYYYY`)

4. **Lab account credentials** from your MicroHack dashboard

## Authentication

The scripts use a device code flow for authentication:

1. When prompted, open https://microsoft.com/devicelogin in your browser
2. Enter the code shown in the terminal
3. Sign in with your **lab account** (from the MicroHack dashboard)
4. Grant permissions when asked

The scripts then use these credentials to authenticate with Fabric and create your lakehouse.

## Manual Setup (If Scripts Fail)

If the automated scripts don't work, follow these manual steps:

1. **Sign in to Fabric:** Go to https://app.fabric.microsoft.com
2. **Select your workspace** from the sidebar (from your MicroHack dashboard)
3. **Create a new Lakehouse:**
   - Click **+ New**
   - Scroll down and select **More options**
   - Find and select **Lakehouse**
   - Enter name: `sales_lakehouse`
   - **Important:** Enable **Schema** support (checkbox or option)
   - Click **Create**

4. **Wait for provisioning** to complete

## Verifying Your Lakehouse

After creation, verify it in Fabric:

1. Go to https://app.fabric.microsoft.com
2. Select your workspace
3. You should see `sales_lakehouse` in the workspace items list
4. Click on it to open it
5. Confirm you can see the **Schema** option in the top-right dropdown

## Next Steps

Once the lakehouse is created:

1. **Import the data loading notebook:**
   - Download [load_sales_lakehouse.ipynb](../notebooks/load_sales_lakehouse.ipynb)
   - In Fabric, go to your workspace
   - Click **+ New** > **Notebook**
   - Or upload/import the .ipynb file

2. **Attach the lakehouse:**
   - Open the notebook
   - In the top-right, find the **Lakehouse** option
   - Select **Add lakehouse**
   - Choose `sales_lakehouse` and **set as default**

3. **Run the notebook:**
   - Execute all cells
   - Wait for completion
   - Verify the output shows:
     - `seed.customers: 5 verified rows`
     - `seed.products: 5 verified rows`
     - `seed.orders: 10 verified rows`
     - Total revenue: **6423.00**

4. **Continue with Lab 04:**
   - Follow steps 4-9 in the [Lab 04 README](../README.md)
   - Create the dbt Job
   - Configure the Fabric Lakehouse adapter
   - Import the dbt project
   - Run your first dbt Build

## Troubleshooting

### Script: "Workspace not found"

**Solution:** Verify the exact workspace name:
```bash
fab list workspaces
```

The name should match exactly what appears in Fabric. It typically looks like:
```
agentic-data-labuser-0146-065d00269d5b
```

### Script: "Failed to authenticate"

**Solution:** Manually authenticate first:
```bash
az login --use-device-code
fab auth login --azure-cli
```

Then run the script again.

### Script: "Lakehouse already exists"

**This is fine!** The script successfully verified that `sales_lakehouse` already exists in your workspace. You can proceed with the next steps.

### Manual: Lakehouse created but no Schema option visible

**Solution:** 
1. Refresh the browser page
2. Wait 1-2 minutes for Fabric to fully provision the SQL analytics endpoint
3. Close and reopen the lakehouse

### Manual: "Cannot access lakehouse"

**Solution:** Ensure you have Contributor role or higher in the workspace. Check with your organizer if you only have Member or Viewer access.

## Resources

- [Lab 04 README](../README.md) - Complete lab instructions
- [Fabric Lakehouse documentation](https://learn.microsoft.com/fabric/data-engineering/create-lakehouse)
- [dbt Fabric adapter](https://learn.microsoft.com/fabric/data-factory/dbt-job-overview)
- [Script details](./README.md) - More information about the automation scripts

## Getting Help

If you encounter issues:

1. Check the troubleshooting section above
2. Review the [Script README](./README.md) for more details
3. Consult the Fabric documentation links above
4. Ask your lab organizer for assistance

---

**You're ready to build your sales data pipeline with dbt and Airflow!** 🚀
