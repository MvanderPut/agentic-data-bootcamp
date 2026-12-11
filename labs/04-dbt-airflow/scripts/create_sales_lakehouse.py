#!/usr/bin/env python3
"""
Create the sales_lakehouse in your Fabric workspace.

Usage:
    python create_sales_lakehouse.py -w <workspace_name>
    python create_sales_lakehouse.py --workspace agentic-data-labuser-0146-065d00269d5b
"""

import argparse
import sys
import json
from pathlib import Path

try:
    import requests
    from azure.identity import AzureCliCredential, InteractiveBrowserCredential
except ImportError:
    print("❌ Required packages not found. Install with:")
    print("   pip install azure-identity requests")
    sys.exit(1)


def print_info(msg: str):
    print(f"ℹ️  {msg}")


def print_success(msg: str):
    print(f"✅ {msg}")


def print_error(msg: str):
    print(f"❌ {msg}")


def print_warning(msg: str):
    print(f"⚠️  {msg}")


def get_access_token():
    """Get access token for Fabric API."""
    try:
        # Try Azure CLI credential first
        credential = AzureCliCredential()
        token = credential.get_token("https://api.fabric.microsoft.com").token
        return token
    except Exception as e:
        print_warning(f"Azure CLI credential failed: {e}")
        print_info("Trying interactive browser login...")
        try:
            credential = InteractiveBrowserCredential()
            token = credential.get_token("https://api.fabric.microsoft.com").token
            return token
        except Exception as e2:
            print_error(f"Interactive login failed: {e2}")
            return None


def find_workspace(access_token: str, workspace_name: str) -> dict:
    """Find a workspace by display name."""
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json",
    }
    
    url = "https://api.fabric.microsoft.com/v1/workspaces"
    
    try:
        response = requests.get(url, headers=headers)
        response.raise_for_status()
        workspaces = response.json().get("value", [])
        
        matching = [w for w in workspaces if w.get("displayName") == workspace_name]
        
        if not matching:
            print_error(f"Workspace '{workspace_name}' not found.")
            if workspaces:
                print_info("Available workspaces:")
                for ws in workspaces[:10]:
                    print(f"  - {ws.get('displayName')} (ID: {ws.get('id')})")
            return None
        
        if len(matching) > 1:
            print_error(f"Multiple workspaces found with name '{workspace_name}'.")
            for ws in matching:
                print(f"  - ID: {ws.get('id')}")
            return None
        
        return matching[0]
    except requests.exceptions.RequestException as e:
        print_error(f"Failed to list workspaces: {e}")
        return None


def create_lakehouse(access_token: str, workspace_id: str) -> dict:
    """Create a lakehouse in the specified workspace."""
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json",
    }
    
    url = f"https://api.fabric.microsoft.com/v1/workspaces/{workspace_id}/items"
    
    payload = {
        "displayName": "sales_lakehouse",
        "description": "Sales data lakehouse for dbt and Airflow lab",
        "type": "Lakehouse",
    }
    
    try:
        response = requests.post(url, headers=headers, json=payload)
        
        # Check if already exists (409 Conflict or similar)
        if response.status_code in (409, 400):
            print_warning(f"Response status: {response.status_code}")
            if "already exists" in response.text or "duplicate" in response.text.lower():
                print_warning("Lakehouse may already exist. Verifying...")
                return None
            print_error(f"Error response: {response.text}")
            return None
        
        response.raise_for_status()
        return response.json()
    except requests.exceptions.RequestException as e:
        print_error(f"Failed to create lakehouse: {e}")
        return None


def verify_lakehouse_exists(access_token: str, workspace_id: str) -> dict:
    """Verify that sales_lakehouse exists in the workspace."""
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Content-Type": "application/json",
    }
    
    url = f"https://api.fabric.microsoft.com/v1/workspaces/{workspace_id}/items"
    
    try:
        response = requests.get(url, headers=headers)
        response.raise_for_status()
        items = response.json().get("value", [])
        
        lakehouse = next(
            (i for i in items if i.get("displayName") == "sales_lakehouse" and i.get("type") == "Lakehouse"),
            None
        )
        return lakehouse
    except requests.exceptions.RequestException as e:
        print_warning(f"Could not verify lakehouse: {e}")
        return None


def main():
    parser = argparse.ArgumentParser(description="Create sales_lakehouse in Fabric workspace")
    parser.add_argument(
        "-w", "--workspace",
        required=True,
        help="Workspace display name (e.g., agentic-data-labuser-0146-065d00269d5b)"
    )
    
    args = parser.parse_args()
    workspace_name = args.workspace
    
    print_info("Creating sales_lakehouse in Fabric...")
    
    # Get access token
    print_info("Authenticating with Fabric API...")
    access_token = get_access_token()
    if not access_token:
        print_error("Failed to get access token. Make sure you're logged in:")
        print("  az login --use-device-code")
        print("  fab auth login --azure-cli")
        return 1
    print_success("Authentication successful")
    
    # Find workspace
    print_info(f"Looking for workspace: {workspace_name}")
    workspace = find_workspace(access_token, workspace_name)
    if not workspace:
        return 1
    
    workspace_id = workspace.get("id")
    workspace_display = workspace.get("displayName")
    print_success(f"Found workspace: {workspace_display} (ID: {workspace_id})")
    
    # Create lakehouse
    print_info("Creating schema-enabled lakehouse 'sales_lakehouse'...")
    lakehouse = create_lakehouse(access_token, workspace_id)
    
    if not lakehouse:
        # Verify it already exists
        print_info("Checking if lakehouse already exists...")
        existing = verify_lakehouse_exists(access_token, workspace_id)
        if existing:
            print_success("Lakehouse 'sales_lakehouse' already exists!")
            print_success(f"Name: {existing.get('displayName')}")
            print_success(f"ID: {existing.get('id')}")
        else:
            print_error("Could not create or find lakehouse")
            return 1
    else:
        print_success("Lakehouse created successfully!")
        print_success(f"Name: {lakehouse.get('displayName')}")
        print_success(f"ID: {lakehouse.get('id')}")
    
    print_success("\nSetup complete! You can now proceed with Lab 04.")
    print_info("Next steps:")
    print("  1. Import the load_sales_lakehouse.ipynb notebook into Fabric")
    print("  2. Attach sales_lakehouse as the default Lakehouse")
    print("  3. Run the notebook to load the seed tables")
    
    return 0


if __name__ == "__main__":
    sys.exit(main())
