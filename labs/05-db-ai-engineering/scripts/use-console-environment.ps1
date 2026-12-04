#Requires -Version 7.0
<#
.SYNOPSIS
  Connects an organizer machine to the shared Lab 05 environment that the bootcamp's console
  deployment created, and optionally makes the signed-in organizer a database administrator.

.DESCRIPTION
  The bootcamp's Lab 00 (labautomation/global-event-deploy.ps1) deploys the Azure SQL database,
  PostgreSQL flexible server and Cosmos DB account into one resource group tagged
  bootcamp-component=lab05-shared, loads the data and gives every participant read-only access. The
  console's own identity is the database administrator, so nothing has to be configured before the
  event. Organizers only need database access for the optional facilitator steps on the day: the
  background workload, the smoke test and applying or resetting the PostgreSQL index.

  This script finds that environment in the given subscription, selects the subscription as the Azure
  CLI default and writes .env.lab, which smoke_test.py, run_sql.py, lab-power.ps1 and the workload read.
  With -GrantMeAccess it also uses the Azure CLI (Contributor on the subscription is enough) to make the
  signed-in organizer:
    - a PostgreSQL Microsoft Entra administrator (PostgreSQL accepts several, so the console keeps its
      access); PostgreSQL must be running, so the script starts it if it is stopped;
    - the Azure SQL Microsoft Entra administrator. Azure SQL has only one, so this replaces the console's
      identity until the next console deployment run, which sets it back; participants keep their access;
    - a Cosmos DB Built-in Data Contributor.
  Without -GrantMeAccess it changes nothing in Azure.

.EXAMPLE
  ./scripts/use-console-environment.ps1 -SubscriptionId 11111111-1111-1111-1111-111111111111 -GrantMeAccess
#>
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [string] $ResourceGroup = '',
    [switch] $GrantMeAccess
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
$me = Invoke-AzJson ad signed-in-user show --query '{id:id, upn:userPrincipalName}'
$tenantId = (Invoke-AzJson account show).tenantId

if ($GrantMeAccess) {
    $pg = $postgres[0]
    if ($pg.state -ne 'Ready') {
        Write-Host "Starting PostgreSQL '$($pg.name)' (currently $($pg.state), a few minutes)..."
        az postgres flexible-server start --resource-group $ResourceGroup --name $pg.name -o none
        if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL did not start; see the Azure CLI error above.' }
    }
    Write-Host "Adding $($me.upn) as a PostgreSQL Microsoft Entra administrator..."
    $body = @{ properties = @{ principalType = 'User'; principalName = $me.upn; tenantId = $tenantId } } | ConvertTo-Json -Compress
    $bodyFile = New-TemporaryFile
    try {
        Set-Content -Path $bodyFile -Value $body -Encoding utf8
        az rest --method put --url "https://management.azure.com$($pg.id)/administrators/$($me.id)?api-version=2024-08-01" `
            --body "@$bodyFile" -o none
        if ($LASTEXITCODE -ne 0) { throw 'Adding the PostgreSQL administrator failed; see the Azure CLI error above.' }
    }
    finally { Remove-Item $bodyFile -ErrorAction SilentlyContinue }
    $deadline = (Get-Date).AddMinutes(10)
    do {
        Start-Sleep -Seconds 10
        $admins = Invoke-AzJson rest --method get --url "https://management.azure.com$($pg.id)/administrators?api-version=2024-08-01"
        $ready = @($admins.value | Where-Object { $_.properties.objectId -eq $me.id }).Count -gt 0
    } until ($ready -or (Get-Date) -gt $deadline)
    if (-not $ready) { throw 'The PostgreSQL administrator did not appear within 10 minutes; run the script again.' }

    Write-Host "Making $($me.upn) the Azure SQL Microsoft Entra administrator (until the next console deployment run)..."
    az sql server ad-admin create --resource-group $ResourceGroup --server-name $sql[0].name --display-name $me.upn --object-id $me.id -o none
    if ($LASTEXITCODE -ne 0) { throw 'Setting the Azure SQL administrator failed; see the Azure CLI error above.' }

    Write-Host "Giving $($me.upn) Cosmos DB Built-in Data Contributor..."
    # A name derived from account and user makes a rerun update the same assignment instead of adding one.
    $hash = [Security.Cryptography.MD5]::HashData([Text.Encoding]::UTF8.GetBytes("$($cosmos[0].id)|$($me.id)|contributor"))
    az cosmosdb sql role assignment create --resource-group $ResourceGroup --account-name $cosmos[0].name --scope '/' `
        --principal-id $me.id --role-definition-id 00000000-0000-0000-0000-000000000002 `
        --role-assignment-id ([guid]::new($hash).ToString()) -o none
    if ($LASTEXITCODE -ne 0) { throw 'Assigning the Cosmos DB data role failed; see the Azure CLI error above.' }
    Write-Host 'Done. New database roles can take a few minutes to take effect.'
}

@"
RESOURCE_GROUP=$ResourceGroup
SUBSCRIPTION_ID=$SubscriptionId
SQL_SERVER_NAME=$($sql[0].name)
PG_SERVER_NAME=$($postgres[0].name)
COSMOS_ACCOUNT=$($cosmos[0].name)
PG_USER=$($me.upn)
TENANT_ID=$tenantId
SQL_SERVER=$($sql[0].fullyQualifiedDomainName)
SQL_DATABASE=checkoutdb
PG_HOST=$($postgres[0].fullyQualifiedDomainName)
PG_DATABASE=checkout
COSMOS_ENDPOINT=$($cosmos[0].documentEndpoint)
COSMOS_DATABASE=checkout
"@ | Set-Content -Path (Join-Path $repoRoot '.env.lab') -Encoding utf8

Write-Host "Wrote .env.lab for '$ResourceGroup'. Your PostgreSQL user name is '$($me.upn)'; your Entra token is the password."
if (-not $GrantMeAccess) { Write-Host 'Add -GrantMeAccess to make yourself a database administrator for the facilitator steps.' }
Get-Content (Join-Path $repoRoot '.env.lab')
