#!/bin/bash
# Create sales_lakehouse in Fabric workspace
# 
# Usage: ./create-sales-lakehouse.sh <workspace_name>
# Example: ./create-sales-lakehouse.sh "agentic-data-labuser-0146-065d00269d5b"

set -e

WORKSPACE_NAME="${1:-}"

if [ -z "$WORKSPACE_NAME" ]; then
    echo "❌ Usage: $0 <workspace_name>"
    echo "Example: $0 'agentic-data-labuser-0146-065d00269d5b'"
    exit 1
fi

echo "ℹ️  Checking authentication..."

# Check if already logged in
if ! az account show > /dev/null 2>&1; then
    echo "⚠️  Not logged in to Azure. Starting device code login..."
    az login --use-device-code
fi

echo "✅ Azure CLI authenticated"

echo "ℹ️  Logging into Fabric CLI..."
fab auth login --azure-cli

echo "✅ Fabric CLI authenticated"

echo "ℹ️  Listing workspaces to find: $WORKSPACE_NAME"
WORKSPACE_ID=$(fab list workspaces -f json | \
    python3 -c "
import sys, json
data = json.load(sys.stdin)
workspaces = data if isinstance(data, list) else data.get('value', [])
matching = [w for w in workspaces if w.get('displayName') == '$WORKSPACE_NAME']
if matching:
    print(matching[0]['id'])
else:
    print('NOT_FOUND', file=sys.stderr)
" 2>&1)

if [ "$WORKSPACE_ID" = "NOT_FOUND" ] || [ -z "$WORKSPACE_ID" ]; then
    echo "❌ Workspace '$WORKSPACE_NAME' not found"
    echo "ℹ️  Available workspaces:"
    fab list workspaces
    exit 1
fi

echo "✅ Found workspace: $WORKSPACE_NAME (ID: $WORKSPACE_ID)"

echo "ℹ️  Creating lakehouse 'sales_lakehouse'..."
fab create lakehouse \
    --workspace-id "$WORKSPACE_ID" \
    --name sales_lakehouse \
    --description "Sales data lakehouse for dbt and Airflow lab" \
    -f json > /tmp/lakehouse.json 2>&1 || {
    echo "⚠️  Creation attempt returned status: $?"
    if grep -q 'sales_lakehouse' /tmp/lakehouse.json || grep -q 'already exists' /tmp/lakehouse.json; then
        echo "⚠️  Lakehouse may already exist. Checking..."
    fi
}

LAKEHOUSE_ID=$(python3 -c "
import json, sys
try:
    with open('/tmp/lakehouse.json') as f:
        data = json.load(f)
        items = data if isinstance(data, list) else [data]
        for item in items:
            if 'id' in item:
                print(item['id'])
                sys.exit(0)
except:
    pass
" 2>/dev/null)

if [ -z "$LAKEHOUSE_ID" ]; then
    echo "ℹ️  Verifying lakehouse exists..."
    LAKEHOUSE_ID=$(fab list items --workspace-id "$WORKSPACE_ID" -f json | \
        python3 -c "
import sys, json
data = json.load(sys.stdin)
items = data if isinstance(data, list) else data.get('value', [])
lakehouse = next((i for i in items if i.get('displayName') == 'sales_lakehouse' and i.get('type') == 'Lakehouse'), None)
if lakehouse:
    print(lakehouse['id'])
else:
    print('', file=sys.stderr)
" 2>&1)
fi

if [ -z "$LAKEHOUSE_ID" ]; then
    echo "❌ Failed to create or find lakehouse"
    exit 1
fi

echo "✅ Lakehouse created successfully!"
echo "✅ Name: sales_lakehouse"
echo "✅ ID: $LAKEHOUSE_ID"
echo ""
echo "✅ Setup complete! You can now proceed with Lab 04."
echo "ℹ️  Next steps:"
echo "  1. Import the load_sales_lakehouse.ipynb notebook into Fabric"
echo "  2. Attach sales_lakehouse as the default Lakehouse"
echo "  3. Run the notebook to load the seed tables"
