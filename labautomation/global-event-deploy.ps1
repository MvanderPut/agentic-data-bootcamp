<#
.SYNOPSIS
    Lab 00, once per event: the shared Lab 05 database environment, left stopped for the organizers.

.DESCRIPTION
    The MicroHack console runs this hook once per event, before any shared-deploy-lab.ps1, in the event's
    lowest-GUID subscription, with the object IDs of every lab user in the event. The console runs it only
    when estimatedGlobalDeploymentDailyCostsUsd in lab-defaults.json is above 5 and this parameter block is
    unchanged. A failure here stops the whole deployment, so invalid settings fail before any Azure call.

    It deploys lab05-shared.bicep into its own resource group (never a participant's):
      - Azure SQL Database (serverless, pauses itself), Azure Database for PostgreSQL flexible server and
        Azure Cosmos DB for NoSQL, all Microsoft Entra only;
      - the organizer group from bootcamp-settings.json as database administrator;
      - every participant: Reader on this resource group only and Cosmos DB Built-in Data Reader.
        SQL and PostgreSQL read-only roles are granted by the organizers' setup script (setup_lab.py).
    PostgreSQL is stopped again before the hook ends, unless it was already running when the hook
    started (organizers had started it). It emits the non-secret host names for every participant.
#>
param(
    [Parameter(Mandatory=$true)] [string]$SubscriptionId,
    [Parameter(Mandatory=$true)] [string[]]$PreferredLocation = @(),
    [Parameter(Mandatory=$false)] [string[]]$AllowedEntraUserIds = @()
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'bootcamp-lab-helpers.ps1')

$settings = Read-LabBootcampSettings -Path (Join-Path $PSScriptRoot 'bootcamp-settings.json')
$lab05 = $settings['lab05']
if ($lab05['enabled'] -isnot [bool]) { throw "bootcamp-settings.json: lab05.enabled must be true or false." }
if (-not $lab05['enabled']) {
    Write-LabLog 'Lab 05 is disabled in bootcamp-settings.json: no shared database environment is deployed.'
    return
}
$organizerGroupId = ([string]$lab05['organizerGroupObjectId']).Trim()
$organizerGroupName = ([string]$lab05['organizerGroupDisplayName']).Trim()
if ($organizerGroupId -notmatch $LabGuidPattern -or -not $organizerGroupName) {
    throw ('Lab 05 needs an organizer group: set lab05.organizerGroupObjectId and lab05.organizerGroupDisplayName in ' +
        'labautomation/bootcamp-settings.json, or set lab05.enabled to false, then re-import the content pack.')
}
$clientIpRanges = @(@($lab05['clientIpRanges']) | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ })
if ($clientIpRanges.Count -eq 0) { throw 'bootcamp-settings.json: lab05.clientIpRanges must list at least one IPv4 address, CIDR range or "*".' }
foreach ($range in $clientIpRanges) {
    if ($range -eq '*') { continue }
    $address, $prefix = $range -split '/', 2
    $parsed = $null
    $validAddress = [ipaddress]::TryParse($address, [ref]$parsed) -and $parsed.AddressFamily -eq 'InterNetwork' -and
        $address -match '^\d{1,3}(\.\d{1,3}){3}$'
    $validPrefix = ($null -eq $prefix) -or ($prefix -match '^\d{1,2}$' -and [int]$prefix -le 32)
    if (-not ($validAddress -and $validPrefix)) { throw "bootcamp-settings.json: '$range' in lab05.clientIpRanges is not an IPv4 address, CIDR range or '*'." }
}

Assert-LabCommand -Name @(
    'Invoke-MhhDeploymentWithRegionFallback', 'Get-MhhStableHash', 'Get-MhhGroupName', 'Update-MhhToken',
    'Get-AzContext', 'Get-AzAccessToken', 'New-AzResourceGroupDeployment'
)
if ($SubscriptionId -notmatch $LabGuidPattern) { throw "SubscriptionId '$SubscriptionId' is not a subscription ID." }
$regions = @(ConvertTo-LabRegionList -Value $PreferredLocation)
if ($regions.Count -eq 0) { throw 'PreferredLocation must contain at least one Azure region.' }
$participantIds = @(ConvertTo-LabParticipantIdList -Value $AllowedEntraUserIds)
if ($participantIds.Count -eq 0) { Write-Warning 'No event participants were supplied: nobody gets access to the Lab 05 databases yet. Rerun the deployment after adding them.' }
$context = Get-AzContext
if ($null -eq $context -or $context.Subscription.Id -ne $SubscriptionId) {
    throw "The Az context is not set to subscription $SubscriptionId; hooks never switch context."
}

try { $eventNames = Get-MhhGroupName }
catch { throw "No MicroHack event ID is available (set MHH_EVENTID for a local test): $($_.Exception.Message)" }
$eventId = [string]$eventNames.GroupName
if (-not $eventId) { throw 'Get-MhhGroupName returned no group name.' }
$eventName = [string]$eventNames.DisplayName
$resourceGroup = 'rg-agentic-data-lab05-' + (Get-MhhStableHash -Value @($eventId, $SubscriptionId) -Length 12)
$tags = @{
    bootcamp             = $LabBootcampTag
    'bootcamp-component' = 'lab05-shared'
    'bootcamp-event'     = $(if ($eventName) { $eventName } else { $eventId })
    'bootcamp-event-id'  = $eventId
}
Write-LabLog "Lab 05 shared environment in '$resourceGroup' for $($participantIds.Count) participant(s); organizer group '$organizerGroupName'."

foreach ($namespace in 'Microsoft.Sql', 'Microsoft.DBforPostgreSQL', 'Microsoft.DocumentDB') {
    Wait-LabProviderRegistration -SubscriptionId $SubscriptionId -Namespace $namespace
}

$group = Get-LabResourceGroup -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup
$resources = @(if ($group) { Get-LabResourceGroupResource -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup })
$existingPostgres = @($resources | Where-Object { [string](Get-LabValue $_ 'type') -eq 'Microsoft.DBforPostgreSQL/flexibleServers' })
if ($existingPostgres.Count -gt 1) { throw "Resource group '$resourceGroup' holds several PostgreSQL servers; resolve them before rerunning." }
$postgresName = if ($existingPostgres.Count -eq 1) { [string](Get-LabValue $existingPostgres[0] 'name') } else { $null }
$postgresStateBefore = $null
if ($postgresName) {
    $postgresStateBefore = [string](Get-LabValue (Get-LabValue (Get-LabPostgresServer -SubscriptionId $SubscriptionId `
                    -ResourceGroupName $resourceGroup -Name $postgresName) 'properties') 'state')
}
# Only a server that was Ready when the run started counts as started by the organizers and keeps
# running. Every other state, including an interrupted start, ends stopped.
$keepPostgresRunning = $postgresStateBefore -eq 'Ready'

# The free tier can only be chosen at creation, and only one account per subscription may use it.
$existingCosmos = @($resources | Where-Object { [string](Get-LabValue $_ 'type') -eq 'Microsoft.DocumentDB/databaseAccounts' })
if ($existingCosmos.Count -gt 0) {
    $account = (Invoke-LabRestRequest -Audience Arm -Uri "$([string](Get-LabValue $existingCosmos[0] 'id'))?api-version=2024-11-15").Body
    $cosmosFreeTier = [bool](Get-LabValue (Get-LabValue $account 'properties') 'enableFreeTier')
}
else {
    $freeTierAccounts = @(Get-LabRestCollection -Audience Arm -Uri "/subscriptions/$SubscriptionId/providers/Microsoft.DocumentDB/databaseAccounts?api-version=2024-11-15" |
            Where-Object { [bool](Get-LabValue (Get-LabValue $_ 'properties') 'enableFreeTier') })
    $cosmosFreeTier = $freeTierAccounts.Count -eq 0
}
Write-LabLog "Cosmos DB free tier: $cosmosFreeTier."

$template = Join-Path $PSScriptRoot 'lab05-shared.bicep'
$parameters = @{
    organizerGroupObjectId = $organizerGroupId
    organizerGroupName     = $organizerGroupName
    participantObjectIds   = $participantIds
    clientIpRanges         = $clientIpRanges
    cosmosFreeTier         = $cosmosFreeTier
    tags                   = $tags
}

$outputs = $null
$failure = $null
try {
    if ($postgresStateBefore -and $postgresStateBefore -ne 'Ready') {
        # Azure applies server changes only to a running server.
        Set-LabPostgresPower -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup -Name $postgresName -Action Start | Out-Null
    }
    Update-MhhToken | Out-Null
    if ($resources.Count -gt 0) {
        # Organizers loaded data into these databases: update them in place, never let the helper recycle the group.
        $location = [string](Get-LabValue $group 'location')
        Write-LabLog "Updating the existing Lab 05 environment in place in '$location'."
        $parameters.location = $location
        $deployment = New-AzResourceGroupDeployment -Name ('agentic-data-lab05-' + (Get-Date -Format 'yyyyMMddHHmmss')) `
            -ResourceGroupName $resourceGroup -TemplateFile $template -TemplateParameterObject $parameters -Mode Incremental -ErrorAction Stop
        if ($deployment.ProvisioningState -ne 'Succeeded') { throw "Lab 05 deployment ended as '$($deployment.ProvisioningState)'." }
        $outputs = @{}
        foreach ($key in $deployment.Outputs.Keys) { $outputs[$key] = $deployment.Outputs[$key].Value }
    }
    else {
        # No -RgOwnerEntraObjectIds: nobody receives Owner on this group, including after a region fallback.
        $result = Invoke-MhhDeploymentWithRegionFallback -PreferredLocations $regions -ResourceGroupName $resourceGroup `
            -TemplateFile $template -TemplateParameterObject $parameters -Tag $tags -DeploymentNamePrefix 'agentic-data-lab05'
        if (-not $result.Success) { throw 'The Lab 05 deployment did not succeed.' }
        $outputs = $result.Outputs
    }
    foreach ($key in 'sqlServerFqdn', 'sqlDatabaseName', 'postgresServerFqdn', 'postgresServerName', 'postgresDatabaseName',
        'cosmosEndpoint', 'cosmosDatabaseName') {
        if (-not $outputs.ContainsKey($key) -or [string]::IsNullOrWhiteSpace([string]$outputs[$key])) {
            throw "The Lab 05 deployment is missing output '$key'; no credentials were published."
        }
    }
    if ($participantIds.Count -gt 0) {
        Set-LabParticipantAzureAccess -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup `
            -ParticipantId $participantIds -ReaderDescription $LabLab05ReaderDescription
    }
}
catch { $failure = $_ }

if (-not $keepPostgresRunning) {
    # Look the servers up again: a deployment that failed after creating one returns no outputs.
    try {
        $serverNames = @(if (Get-LabResourceGroup -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup) {
                Get-LabResourceGroupResource -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup |
                    Where-Object { [string](Get-LabValue $_ 'type') -eq 'Microsoft.DBforPostgreSQL/flexibleServers' } |
                    ForEach-Object { [string](Get-LabValue $_ 'name') }
            })
        foreach ($serverName in $serverNames) {
            Set-LabPostgresPower -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup -Name $serverName -Action Stop | Out-Null
        }
    }
    catch {
        if ($null -ne $failure) { Write-Warning "PostgreSQL could not be stopped after the failed run: $($_.Exception.Message) Stop it with organizer/Invoke-BootcampLifecycle.ps1." }
        else { throw "The Lab 05 environment is ready but PostgreSQL could not be stopped: $($_.Exception.Message) No credentials were published." }
    }
}
if ($null -ne $failure) { throw $failure }
Write-LabLog "Lab 05 environment ready; PostgreSQL is $(if ($keepPostgresRunning) { 'running, as organizers left it' } else { 'stopped until organizers start it' })."

# Delivered to every lab user in the event. Host names only; access is Microsoft Entra.
@{ HackboxCredential = @{ name = 'Lab 05 resource group'; value = $resourceGroup; note = 'Shared, read-only Lab 05 databases.' } }
@{ HackboxCredential = @{ name = 'Lab 05 SQL server'; value = [string]$outputs['sqlServerFqdn']; note = 'Microsoft Entra authentication with your lab account.' } }
@{ HackboxCredential = @{ name = 'Lab 05 SQL database'; value = [string]$outputs['sqlDatabaseName']; note = 'Track A.' } }
@{ HackboxCredential = @{ name = 'Lab 05 PostgreSQL host'; value = [string]$outputs['postgresServerFqdn']; note = 'Started by the organizers for the Lab 05 session.' } }
@{ HackboxCredential = @{ name = 'Lab 05 PostgreSQL database'; value = [string]$outputs['postgresDatabaseName']; note = 'Track B. User name: your lab account.' } }
@{ HackboxCredential = @{ name = 'Lab 05 Cosmos DB endpoint'; value = [string]$outputs['cosmosEndpoint']; note = 'Track C. Read-only data access.' } }
@{ HackboxCredential = @{ name = 'Lab 05 Cosmos DB database'; value = [string]$outputs['cosmosDatabaseName']; note = 'Track C.' } }
