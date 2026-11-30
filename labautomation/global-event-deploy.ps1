<#
.SYNOPSIS
    Lab 00, once per event: the shared Lab 05 database environment, loaded, granted and left stopped.

.DESCRIPTION
    The MicroHack console runs this hook once per event, before any shared-deploy-lab.ps1, in the event's
    lowest-GUID subscription, with the object IDs of every lab user in the event. The console runs it only
    when estimatedGlobalDeploymentDailyCostsUsd in lab-defaults.json is above 5 and this parameter block is
    unchanged. It needs no configuration.

    It deploys lab05-shared.bicep into its own resource group (never a participant's):
      - Azure SQL Database (serverless, pauses itself), Azure Database for PostgreSQL flexible server and
        Azure Cosmos DB for NoSQL, all Microsoft Entra only;
      - the console's deploying identity as SQL and PostgreSQL administrator and Cosmos DB data contributor;
      - every participant: Reader on this resource group only and Cosmos DB Built-in Data Reader.
    Then, signed in as the deploying identity (lab05-data-helpers.ps1), it does what the lab's facilitator
    did before each event: loads the data, turns on monitoring and gives every participant a read-only
    login on SQL and PostgreSQL. A rerun skips the finished work and adds participants who joined later.
    A data step that fails is reported as a warning, so it never stops the other labs from deploying; rerun
    the deployment to finish it. PostgreSQL is stopped before the hook ends, unless it was already running
    when the hook started (organizers had started it). It emits the non-secret host names for every
    participant; no administrator credential exists to emit.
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
. (Join-Path $PSScriptRoot 'lab05-data-helpers.ps1')

Assert-LabCommand -Name @(
    'Invoke-MhhDeploymentWithRegionFallback', 'Get-MhhStableHash', 'Get-MhhGroupName', 'Get-MhhLabUser', 'Update-MhhToken',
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

# The deploying identity administers the databases, so no organizer account or group has to be configured.
$principal = Get-LabDeployingPrincipal
if ($principal.Kind -eq 'ServicePrincipal' -and -not $principal.AppId) {
    throw 'The deploying service principal''s token has no application ID (appid) claim, which Azure SQL needs to make it the administrator.'
}
if ($principal.ObjectId -in $participantIds) {
    Write-Warning 'The deploying identity is also an event participant; it keeps its administrator access and gets no participant login.'
    $participantIds = @($participantIds | Where-Object { $_ -ne $principal.ObjectId })
}
$participants = @(foreach ($user in @(if ($participantIds.Count -gt 0) { Get-MhhLabUser -UserId $participantIds })) {
        $upn = [string]$user.UserPrincipalName
        if ($upn -notmatch '^[^@\s]+@[^@\s]+$') { throw "Get-MhhLabUser returned no user principal name for $($user.Id)." }
        [pscustomobject]@{ Id = ([string]$user.Id).ToLowerInvariant(); UserPrincipalName = $upn }
    })
$resourceGroup = 'rg-agentic-data-lab05-' + (Get-MhhStableHash -Value @($eventId, $SubscriptionId) -Length 12)
$tags = @{
    bootcamp             = $LabBootcampTag
    'bootcamp-component' = 'lab05-shared'
    'bootcamp-event'     = $(if ($eventName) { $eventName } else { $eventId })
    'bootcamp-event-id'  = $eventId
}
Write-LabLog "Lab 05 shared environment in '$resourceGroup' for $($participantIds.Count) participant(s)."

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

# The free tier can only be chosen at creation, only one account per subscription may use it, and
# Microsoft-internal subscriptions, such as the MicroHack lab subscriptions, cannot use it at all.
$quotaId = [string](Get-LabValue (Get-LabValue (Invoke-LabRestRequest -Audience Arm `
                -Uri "/subscriptions/${SubscriptionId}?api-version=2022-12-01").Body 'subscriptionPolicies') 'quotaId')
$existingCosmos = @($resources | Where-Object { [string](Get-LabValue $_ 'type') -eq 'Microsoft.DocumentDB/databaseAccounts' })
if ($quotaId -like 'Internal*') {
    $cosmosFreeTier = $false
}
elseif ($existingCosmos.Count -gt 0) {
    $account = (Invoke-LabRestRequest -Audience Arm -Uri "$([string](Get-LabValue $existingCosmos[0] 'id'))?api-version=2024-11-15").Body
    $cosmosFreeTier = [bool](Get-LabValue (Get-LabValue $account 'properties') 'enableFreeTier')
}
else {
    $freeTierAccounts = @(Get-LabRestCollection -Audience Arm -Uri "/subscriptions/$SubscriptionId/providers/Microsoft.DocumentDB/databaseAccounts?api-version=2024-11-15" |
            Where-Object { [bool](Get-LabValue (Get-LabValue $_ 'properties') 'enableFreeTier') })
    $cosmosFreeTier = $freeTierAccounts.Count -eq 0
}
Write-LabLog "Cosmos DB free tier: $cosmosFreeTier (subscription offer '$quotaId')."

$template = Join-Path $PSScriptRoot 'lab05-shared.bicep'
$parameters = @{
    adminObjectId        = $principal.ObjectId
    adminPrincipalType   = $principal.Kind
    adminSqlSid          = $(if ($principal.Kind -eq 'User') { $principal.ObjectId } else { $principal.AppId })
    adminLogin           = $(if ($principal.Kind -eq 'User') { $principal.CapacityAdministrator } else { 'agentic-data-bootcamp-console' })
    participantObjectIds = $participantIds
    cosmosFreeTier       = $cosmosFreeTier
    tags                 = $tags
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
        'cosmosEndpoint', 'cosmosAccountName', 'cosmosDatabaseName', 'cosmosContainerThroughput') {
        if (-not $outputs.ContainsKey($key) -or [string]::IsNullOrWhiteSpace([string]$outputs[$key])) {
            throw "The Lab 05 deployment is missing output '$key'; no credentials were published."
        }
    }
    if ($participantIds.Count -gt 0) {
        Set-LabParticipantAzureAccess -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup `
            -ParticipantId $participantIds -ReaderDescription $LabLab05ReaderDescription
    }
    try {
        Initialize-Lab05Data -SubscriptionId $SubscriptionId -ResourceGroupName $resourceGroup -Outputs $outputs `
            -Administrator $principal -Participants $participants
        Write-LabLog 'Lab 05 data, monitoring and participant logins are ready.'
    }
    catch {
        # A failure here must not block every other lab of the event: the global stage stops them all.
        Write-Warning ("Lab 05 is deployed, but its data setup did not finish: $($_.Exception.Message) " +
            'Rerun the deployment to finish it; finished steps are skipped.')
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
