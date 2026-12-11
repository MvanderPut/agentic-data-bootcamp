<#
.SYNOPSIS
    Create the sales_lakehouse in your Fabric workspace.

.DESCRIPTION
    Signs in with the Azure CLI and creates a schema-enabled Lakehouse named
    'sales_lakehouse' in the workspace specified. The workspace must exist and
    you must have Contributor role or higher.

.PARAMETER WorkspaceName
    The Fabric workspace name or display name. Example: 'agentic-data-labuser-0146-065d00269d5b'
    
.EXAMPLE
    .\create-sales-lakehouse.ps1 -WorkspaceName 'agentic-data-labuser-0146-065d00269d5b'
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$WorkspaceName
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Helper functions
function Write-LogInfo {
    param([string]$Message)
    Write-Host "ℹ️  $Message" -ForegroundColor Cyan
}

function Write-LogSuccess {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-LogError {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

function Write-LogWarning {
    param([string]$Message)
    Write-Host "⚠️  $Message" -ForegroundColor Yellow
}

# Check if fabric CLI is available
Write-LogInfo "Checking Fabric CLI availability..."
try {
    $version = fab --version 2>&1
    Write-LogSuccess "Fabric CLI found: $version"
}
catch {
    Write-LogError "Fabric CLI is not installed or not in PATH. Install it with 'pip install fabric-cli'."
    exit 1
}

# Check if signed in to Fabric
Write-LogInfo "Checking Fabric authentication..."
$authStatus = fab auth status 2>&1
if ($authStatus -match 'not logged in|No token|credentials' -or $LASTEXITCODE -ne 0) {
    Write-LogWarning "Not signed in to Fabric. Please sign in first with:"
    Write-Host "  az login --use-device-code" -ForegroundColor Yellow
    Write-Host "  fab auth login --azure-cli" -ForegroundColor Yellow
    exit 1
}
Write-LogSuccess "Fabric authentication confirmed."

# Find the workspace
Write-LogInfo "Looking for workspace: $WorkspaceName"
try {
    $listOutput = fab list workspaces --filter "displayName eq '$WorkspaceName'" -f json 2>&1
    $workspaces = $listOutput | ConvertFrom-Json
    
    if (-not $workspaces -or $workspaces.Count -eq 0) {
        # Try alternate filter approach
        $listOutput = fab list workspaces -f json 2>&1
        $allWorkspaces = $listOutput | ConvertFrom-Json
        $matchingWorkspaces = $allWorkspaces | Where-Object { $_.displayName -eq $WorkspaceName }
        $workspaces = @($matchingWorkspaces)
    }
    
    if ($workspaces.Count -eq 0) {
        Write-LogError "Workspace '$WorkspaceName' not found. Available workspaces:"
        fab list workspaces
        exit 1
    }
    if ($workspaces.Count -gt 1) {
        Write-LogError "Multiple workspaces found with name '$WorkspaceName'. Specify the unique ID instead."
        $workspaces | ForEach-Object { Write-Host "  - $($_.id): $($_.displayName)" }
        exit 1
    }
}
catch {
    Write-LogError "Failed to list workspaces: $_"
    Write-LogInfo "Make sure you're signed in: fab auth login --azure-cli"
    exit 1
}

$workspaceId = $workspaces[0].id
$workspaceDisplayName = $workspaces[0].displayName
Write-LogSuccess "Found workspace: $workspaceDisplayName (ID: $workspaceId)"

# Create the lakehouse
Write-LogInfo "Creating schema-enabled lakehouse 'sales_lakehouse' in workspace '$workspaceDisplayName'..."
try {
    $createCmd = "fab create lakehouse --workspace-id $workspaceId --name sales_lakehouse --description 'Sales data lakehouse for dbt and Airflow lab' -f json"
    $output = Invoke-Expression $createCmd 2>&1
    
    if ($LASTEXITCODE -ne 0) {
        Write-LogWarning "Command output: $output"
        # Check if already exists
        if ($output -match 'already exists|duplicate|conflict' -or $output -match 'sales_lakehouse') {
            Write-LogWarning "Lakehouse 'sales_lakehouse' may already exist in this workspace."
            Write-LogInfo "Verifying lakehouse exists..."
            $listCmd = "fab list items --workspace-id $workspaceId --filter 'type eq ''Lakehouse''' -f json"
            $items = Invoke-Expression $listCmd 2>&1 | ConvertFrom-Json
            $existingLakehouse = $items | Where-Object { $_.displayName -eq 'sales_lakehouse' }
            if ($existingLakehouse) {
                Write-LogSuccess "Lakehouse 'sales_lakehouse' already exists in workspace '$workspaceDisplayName'."
                Write-LogSuccess "Lakehouse ID: $($existingLakehouse.id)"
                exit 0
            }
        }
        Write-LogError "Failed to create lakehouse: $output"
        exit 1
    }
    
    # Parse the response
    $lakehouses = $output | ConvertFrom-Json
    if ($lakehouses -is [array]) {
        $lakehouse = $lakehouses[0]
    } else {
        $lakehouse = $lakehouses
    }
    
    Write-LogSuccess "Lakehouse created successfully!"
    Write-LogSuccess "Name: $($lakehouse.displayName)"
    Write-LogSuccess "ID: $($lakehouse.id)"
}
catch {
    Write-LogError "Exception while creating lakehouse: $_"
    
    # Fallback: check if it already exists
    Write-LogInfo "Checking if lakehouse already exists..."
    try {
        $listCmd = "fab list items --workspace-id $workspaceId --filter 'type eq ''Lakehouse''' -f json"
        $items = Invoke-Expression $listCmd 2>&1 | ConvertFrom-Json
        $existingLakehouse = $items | Where-Object { $_.displayName -eq 'sales_lakehouse' }
        if ($existingLakehouse) {
            Write-LogSuccess "Lakehouse 'sales_lakehouse' already exists in workspace '$workspaceDisplayName'."
            Write-LogSuccess "Lakehouse ID: $($existingLakehouse.id)"
            exit 0
        }
    }
    catch {
        Write-LogWarning "Could not verify existing lakehouse: $_"
    }
    exit 1
}

Write-LogSuccess "Setup complete! You can now proceed with Lab 04."
Write-LogInfo "Next steps:"
Write-Host "  1. Import the load_sales_lakehouse.ipynb notebook into Fabric"
Write-Host "  2. Attach sales_lakehouse as the default Lakehouse"
Write-Host "  3. Run the notebook to load the seed tables"
