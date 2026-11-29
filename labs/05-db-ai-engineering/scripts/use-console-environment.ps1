#Requires -Version 7.0
<#
.SYNOPSIS
  Writes the organizer settings (.env.lab) for the shared Lab 05 environment that the bootcamp's
  console deployment created.

.DESCRIPTION
  The bootcamp's Lab 00 (labautomation/global-event-deploy.ps1) deploys the Azure SQL database,
  PostgreSQL flexible server and Cosmos DB account into one resource group tagged
  bootcamp-component=lab05-shared, with the organizer group as database administrator.
  This script finds that environment in the given subscription, reads its host names and the
  PostgreSQL administrator name (the organizer group, which organizers use as PostgreSQL user name),
  and writes .env.lab, which setup_lab.py, smoke_test.py, run_sql.py, lab-power.ps1 and the workload
  read. It changes nothing in Azure. It selects the subscription as the Azure CLI default, because
  lab-power.ps1 and the Cosmos DB seed script use the default subscription.

.EXAMPLE
  ./scripts/use-console-environment.ps1 -SubscriptionId 11111111-1111-1111-1111-111111111111
#>
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [string] $ResourceGroup = ''
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot

function Invoke-AzJson {
    $output = az @args -o json
    if ($LASTEXITCODE -ne 0) { throw "az $($args -join ' ') failed; see the Azure CLI error above." }
    if ($output) { $output | ConvertFrom-Json } else { $null }
}

az account set --subscription $SubscriptionId
if ($LASTEXITCODE -ne 0) { throw "Cannot select subscription $SubscriptionId. Run 'az login --tenant <tenant-id>' as an organizer." }
Write-Host "Azure CLI default subscription: $SubscriptionId"

if (-not $ResourceGroup) {
    $servers = @(Invoke-AzJson resource list --tag bootcamp-component=lab05-shared `
            --query "[?type=='Microsoft.DBforPostgreSQL/flexibleServers'].resourceGroup")
    $groups = @($servers | Select-Object -Unique)
    if ($groups.Count -ne 1) {
        throw "Found $($groups.Count) Lab 05 environments in subscription $SubscriptionId. Pass -ResourceGroup (the dashboard's 'Lab 05 resource group')."
    }
    $ResourceGroup = $groups[0]
}

$sql = @(Invoke-AzJson sql server list --resource-group $ResourceGroup)
$postgres = @(Invoke-AzJson postgres flexible-server list --resource-group $ResourceGroup)
$cosmos = @(Invoke-AzJson cosmosdb list --resource-group $ResourceGroup)
if ($sql.Count -ne 1 -or $postgres.Count -ne 1 -or $cosmos.Count -ne 1) {
    throw "Resource group '$ResourceGroup' does not hold exactly one SQL server, PostgreSQL server and Cosmos DB account."
}
$adminUrl = "https://management.azure.com/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/" +
    "Microsoft.DBforPostgreSQL/flexibleServers/$($postgres[0].name)/administrators?api-version=2024-08-01"
$admins = Invoke-AzJson rest --method get --url $adminUrl
$organizerRole = @($admins.value | Where-Object { $_.properties.principalType -eq 'Group' } |
        ForEach-Object { $_.properties.principalName })[0]
if (-not $organizerRole) { throw "PostgreSQL server '$($postgres[0].name)' has no Entra group administrator." }
$tenantId = (Invoke-AzJson account show).tenantId

@"
RESOURCE_GROUP=$ResourceGroup
SUBSCRIPTION_ID=$SubscriptionId
SQL_SERVER_NAME=$($sql[0].name)
PG_SERVER_NAME=$($postgres[0].name)
COSMOS_ACCOUNT=$($cosmos[0].name)
PG_USER=$organizerRole
TENANT_ID=$tenantId
SQL_SERVER=$($sql[0].fullyQualifiedDomainName)
SQL_DATABASE=checkoutdb
PG_HOST=$($postgres[0].fullyQualifiedDomainName)
PG_DATABASE=checkout
COSMOS_ENDPOINT=$($cosmos[0].documentEndpoint)
COSMOS_DATABASE=checkout
"@ | Set-Content -Path (Join-Path $repoRoot '.env.lab') -Encoding utf8

Write-Host "Wrote .env.lab for '$ResourceGroup'. Sign in to PostgreSQL as '$organizerRole' (your Entra token as password)."
Get-Content (Join-Path $repoRoot '.env.lab')
