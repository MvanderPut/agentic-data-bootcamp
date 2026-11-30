<#
.SYNOPSIS
    Lab 00 for one participant: everything the bootcamp needs, paused until the organizers activate it.

.DESCRIPTION
    The MicroHack console runs this hook once per participant, in parallel, with Az PowerShell and the
    Azure CLI already signed in to that participant's subscription. It:
      1. deploys participant.bicep into the participant's resource group: a dedicated F2 Fabric capacity
         administered only by the deploying identity, plus the Lab 06 Cosmos DB and Foundry accounts.
         First runs use the platform's region fallback; reruns update the populated group in place;
      2. creates or reuses the participant's event-unique Fabric workspace, assigns it to that capacity,
         keeps its Spark runtime on 2.0, grants the participant the Contributor workspace role and
         provisions the workspace identity (Contributor) that Lab 04's optional Airflow step signs in with;
      3. replaces the platform's Azure grants (Owner on the group, Reader on the subscription) with Reader
         on this group only, and fails if any other Azure role remains;
      4. pauses the capacity again, unless it was already Active when the hook started (the organizers
         had activated it), so a deployment made days ahead costs no capacity compute;
      5. emits the dashboard entries, only after all of the above succeeded.
    It creates no Fabric item: every lab starts from the workspace as the labs describe.
    See README.md in this folder for tenant prerequisites, cost, quota, lifecycle and cleanup.
#>
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('subscription','resourcegroup','resourcegroup-with-subscriptionowner')]
    [string]$DeploymentType,

    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId,

    [string]$ResourceGroupName = "",

    [string[]]$PreferredLocation = @(),

    [string[]]$AllowedEntraUserIds = @()
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'bootcamp-lab-helpers.ps1')

$labSku = 'F2'
$labWorkspaceRole = 'Contributor'
$labRuntimeVersion = '2.0'

Assert-LabCommand -Name @(
    'Invoke-MhhDeploymentWithRegionFallback', 'Get-MhhStableHash', 'Get-MhhGroupName', 'Get-MhhLabUser',
    'Update-MhhToken', 'Get-AzContext', 'Get-AzAccessToken', 'New-AzResourceGroupDeployment'
)

# Validate the platform inputs here: the param block stays exactly as the platform contract documents it.
if ($SubscriptionId -notmatch $LabGuidPattern) { throw "SubscriptionId '$SubscriptionId' is not a subscription ID." }
$participantIds = @(ConvertTo-LabParticipantIdList -Value $AllowedEntraUserIds)
if ($participantIds.Count -eq 0) { throw "AllowedEntraUserIds must contain the participant's Entra object ID." }
$regions = @(ConvertTo-LabRegionList -Value $PreferredLocation)
if ($regions.Count -eq 0) { throw 'PreferredLocation must contain at least one Azure region.' }
$context = Get-AzContext
if ($null -eq $context -or $context.Subscription.Id -ne $SubscriptionId) {
    throw "The Az context is not set to subscription $SubscriptionId; hooks never switch context."
}

try { $eventNames = Get-MhhGroupName }
catch { throw "No MicroHack event ID is available (set MHH_EVENTID for a local test): $($_.Exception.Message)" }
$eventId = [string]$eventNames.GroupName
if (-not $eventId) { throw 'Get-MhhGroupName returned no group name.' }
$eventName = [string]$eventNames.DisplayName

if ($DeploymentType -eq 'subscription') {
    # The platform creates no resource group in subscription mode: derive a stable one for this lab.
    $labResourceGroup = 'rg-agentic-data-' + (Get-MhhStableHash -Value (@($eventId, $SubscriptionId) + $participantIds) -Length 12)
}
elseif ([string]::IsNullOrWhiteSpace($ResourceGroupName)) {
    throw "DeploymentType '$DeploymentType' requires the participant's ResourceGroupName."
}
else {
    $labResourceGroup = $ResourceGroupName
}

# Only the deploying identity administers the capacity and the workspace; participants never do.
$principal = Get-LabDeployingPrincipal
if ($participantIds -contains $principal.ObjectId) {
    throw "The deploying identity is also a participant. For a local test, pass another test user's object ID in AllowedEntraUserIds."
}
$labUsers = @(Get-MhhLabUser -UserId $participantIds)
if ($labUsers.Count -ne $participantIds.Count) { throw 'Get-MhhLabUser did not resolve every participant.' }
$primaryUser = $labUsers | Sort-Object -Property Id | Select-Object -First 1
$shortName = (([string]$primaryUser.ShortName).ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
if ($shortName.Length -gt 24) { $shortName = $shortName.Substring(0, 24).Trim('-') }
if (-not $shortName) { $shortName = 'participant' }
$userNames = ($labUsers | ForEach-Object { [string]$_.UserPrincipalName }) -join ', '

# Workspaces are tenant-wide and outlive the resource group. Naming each one per event and participant
# lets a rerun reuse its own workspace while a later event never inherits an earlier participant's.
$workspaceName = "agentic-data-$shortName-" + (Get-MhhStableHash -Value (@($eventId) + $participantIds) -Length 12)
$capacityName = 'adbf2' + (Get-MhhStableHash -Value (@($eventId, $SubscriptionId, $labResourceGroup) + $participantIds) -Length 12)
if ($capacityName -notmatch '^[a-z][a-z0-9]{2,62}$') { throw "Capacity name '$capacityName' breaks the Fabric naming rules." }
$workspaceDescription = "Agentic Data Bootcamp workspace for $userNames (Labs 02-04). Event $eventId. Capacity $capacityName " +
    "in resource group $labResourceGroup, subscription $SubscriptionId. Created by labautomation/deploy-lab.ps1; " +
    'delete it after the event.'
$tags = @{
    bootcamp            = $LabBootcampTag
    'bootcamp-event'    = $(if ($eventName) { $eventName } else { $eventId })
    'bootcamp-event-id' = $eventId
}
Write-LabLog "Participant(s) $userNames; workspace '$workspaceName'; capacity '$capacityName' in '$labResourceGroup'."

# shared-deploy-lab.ps1 registers these once per subscription. Re-check, and register only if it did not run.
foreach ($namespace in 'Microsoft.Fabric', 'Microsoft.DocumentDB', 'Microsoft.CognitiveServices') {
    Wait-LabProviderRegistration -SubscriptionId $SubscriptionId -Namespace $namespace
}

# Keep only the preferred regions that offer the SKU, so region fallback never recycles the group for nothing.
$skuRegions = @(Get-LabFabricSkuRegion -SubscriptionId $SubscriptionId -SkuName $labSku)
$candidateRegions = @(foreach ($region in $regions) {
        if ($skuRegions -contains $region) { $region }
        else { Write-Warning "Skipping region '$region': Microsoft.Fabric does not offer $labSku there for this subscription." }
    })
if ($candidateRegions.Count -eq 0) {
    throw "None of the preferred regions offers Fabric $labSku for this subscription: $($regions -join ', ')."
}

$group = Get-LabResourceGroup -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup
if ($group) {
    # Withdraw the platform's Owner grant before anything is built; the final check below repeats this.
    Set-LabParticipantAzureAccess -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -ParticipantId $participantIds `
        -ReaderDescription $LabParticipantReaderDescription -OwnResourceGroupName $labResourceGroup
}
$existingResources = @(if ($group) { Get-LabResourceGroupResource -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup })
# The Lab 06 account names end with the trailing number of a console resource group (rg-labuser-0010 gives
# 0010), so organizers can tell participants apart. A rerun keeps the accounts the group already holds,
# including ones created under an earlier naming scheme, so it never builds a second pair next to them.
$participantNumber = if ($labResourceGroup -match '-(\d{1,8})$') { $Matches[1] } else { '' }
$existingLab06 = @{}
foreach ($type in 'Microsoft.DocumentDB/databaseAccounts', 'Microsoft.CognitiveServices/accounts') {
    $names = @($existingResources | Where-Object { [string](Get-LabValue $_ 'type') -eq $type } | ForEach-Object { [string](Get-LabValue $_ 'name') })
    if ($names.Count -gt 1) { throw "Resource group '$labResourceGroup' holds several $type resources ($($names -join ', ')); keep one before rerunning." }
    $existingLab06[$type] = if ($names.Count -eq 1) { $names[0] } else { '' }
}
$capacityStateBefore = if ($group) { Get-LabCapacityState -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -Name $capacityName } else { $null }
# Only a capacity that was Active when the run started counts as activated by the organizers and stays
# Active. Every other state, including an interrupted resume, ends paused.
$keepCapacityActive = $capacityStateBefore -eq 'Active'
Write-LabLog "Capacity state before this run: $(if ($capacityStateBefore) { $capacityStateBefore } else { 'not created yet' })."

$template = Join-Path $PSScriptRoot 'participant.bicep'
$templateParameters = @{
    capacityName                    = $capacityName
    capacityAdministrators          = @($principal.CapacityAdministrator)
    participantObjectIds            = $participantIds
    tags                            = $tags
    lab06ParticipantNumber          = $participantNumber
    lab06ExistingCosmosAccountName  = $existingLab06['Microsoft.DocumentDB/databaseAccounts']
    lab06ExistingFoundryAccountName = $existingLab06['Microsoft.CognitiveServices/accounts']
}

$failure = $null
$outputs = $null
$locationUsed = $null
$workspaceId = $null
$regionLabel = $null
try {
    if ($capacityStateBefore -and $capacityStateBefore -ne 'Active') {
        # The template updates the capacity and the workspace needs it: resume now, pause again at the end.
        Wait-LabCapacityActive -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -Name $capacityName | Out-Null
    }
    Update-MhhToken | Out-Null
    if ($existingResources.Count -gt 0) {
        # A populated group holds participant work (lab items, chats, vectors): update it in place and never
        # let the region-fallback helper recycle it.
        $locationUsed = [string](Get-LabValue $group 'location')
        if ($locationUsed -notin $candidateRegions) {
            Write-Warning "Resource group '$labResourceGroup' is in '$locationUsed', which is not a preferred region offering $labSku. Updating it in place."
        }
        $templateParameters.location = $locationUsed
        Write-LabLog "Updating the existing environment in place in '$locationUsed'."
        $deployment = New-AzResourceGroupDeployment -Name ('agentic-data-' + (Get-Date -Format 'yyyyMMddHHmmss')) `
            -ResourceGroupName $labResourceGroup -TemplateFile $template -TemplateParameterObject $templateParameters -Mode Incremental -ErrorAction Stop
        if ($deployment.ProvisioningState -ne 'Succeeded') { throw "Deployment ended as '$($deployment.ProvisioningState)'." }
        $outputs = @{}
        foreach ($key in $deployment.Outputs.Keys) { $outputs[$key] = $deployment.Outputs[$key].Value }
    }
    else {
        Write-LabLog "Deploying capacity '$capacityName' ($labSku) and the Lab 06 accounts; regions in order: $($candidateRegions -join ', ')."
        # No -RgOwnerEntraObjectIds: a recreated group must not hand the participant Owner again.
        $result = Invoke-MhhDeploymentWithRegionFallback -PreferredLocations $candidateRegions -ResourceGroupName $labResourceGroup `
            -TemplateFile $template -TemplateParameterObject $templateParameters -DeploymentNamePrefix 'agentic-data'
        if (-not $result.Success) { throw 'The participant deployment did not succeed.' }
        $outputs = $result.Outputs
        $locationUsed = [string]$result.LocationUsed
    }
    foreach ($key in 'capacityName', 'cosmosAccountName', 'cosmosEndpoint', 'cosmosDatabase', 'foundryEndpoint', 'openAiEndpoint',
        'chatDeployment', 'embeddingDeployment', 'embeddingDimensions') {
        if (-not $outputs.ContainsKey($key) -or [string]::IsNullOrWhiteSpace([string]$outputs[$key])) {
            throw "The deployment is missing output '$key'; no credentials were published."
        }
    }
    if ([string]$outputs['capacityName'] -ne $capacityName) { throw "The deployment reports capacity '$($outputs['capacityName'])', not '$capacityName'." }
    Write-LabLog "Template deployed in region '$locationUsed'."

    $capacity = Wait-LabCapacityActive -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -Name $capacityName
    $capacityRegion = ([string](Get-LabValue $capacity 'location')).Replace(' ', '').ToLowerInvariant()
    $fabricCapacity = Resolve-LabFabricCapacity -Name $capacityName -SkuName $labSku -Region $capacityRegion
    $fabricCapacityId = [string](Get-LabValue $fabricCapacity 'id')
    if ($fabricCapacityId -notmatch $LabGuidPattern) { throw "Fabric returned no capacity ID for '$capacityName'." }
    Write-LabLog "Capacity '$capacityName' is Active in '$capacityRegion' (Fabric capacity ID $fabricCapacityId)."

    $found = @(Find-LabWorkspace -DisplayName $workspaceName)
    if ($found.Count -gt 1) { throw "Several workspaces are named '$workspaceName'; resolve them manually before rerunning." }
    if ($found.Count -eq 1) {
        $workspaceId = [string](Get-LabValue $found[0] 'id')
        Write-LabLog "Reusing workspace '$workspaceName' ($workspaceId)."
    }
    else {
        $createRequest = @{ displayName = $workspaceName; description = $workspaceDescription; capacityId = $fabricCapacityId }
        $created = Invoke-LabRestRequest -Audience Fabric -Method POST -Uri '/v1/workspaces' -Body $createRequest `
            -PassThruStatus 400, 401, 403, 409
        if ($created.StatusCode -in 200, 201) {
            $workspaceId = [string](Get-LabValue $created.Body 'id')
            Write-LabLog "Created workspace '$workspaceName' ($workspaceId)."
        }
        else {
            # A response lost during an earlier attempt can leave the workspace behind: look once more.
            $found = @(Find-LabWorkspace -DisplayName $workspaceName)
            if ($found.Count -ne 1) {
                throw ((Format-LabRestError -Method POST -Uri '/v1/workspaces' -StatusCode $created.StatusCode -Body $created.Body) +
                    ". Check that the tenant settings 'Service principals can create workspaces, connections, and deployment " +
                    "pipelines' and 'Service principals can call Fabric public APIs' include the platform service principal, " +
                    "and that no workspace outside its access already uses the name '$workspaceName'.")
            }
            $workspaceId = [string](Get-LabValue $found[0] 'id')
            Write-LabLog "Found workspace '$workspaceName' ($workspaceId) from an earlier attempt."
        }
    }
    if ($workspaceId -notmatch $LabGuidPattern) { throw "Fabric returned no workspace ID for '$workspaceName'." }

    # Assign the workspace to the current capacity, including after a region-fallback recreate.
    Invoke-LabNotFoundRetry { Sync-LabWorkspaceCapacity -WorkspaceId $workspaceId -CapacityId $fabricCapacityId } | Out-Null

    # Lab 03 relies on Fabric Runtime 2.0, the default for new workspaces.
    try {
        $currentRuntime = Invoke-LabNotFoundRetry { Get-LabWorkspaceRuntime -WorkspaceId $workspaceId }
    }
    catch {
        $currentRuntime = $null
        Write-Warning "Could not read the workspace Spark runtime; new workspaces default to $labRuntimeVersion. $($_.Exception.Message)"
    }
    if ($null -ne $currentRuntime -and $currentRuntime -ne $labRuntimeVersion) {
        Write-LabLog "Setting the workspace Spark runtime from '$currentRuntime' to $labRuntimeVersion."
        Sync-LabWorkspaceRuntime -WorkspaceId $workspaceId -RuntimeVersion $labRuntimeVersion
    }

    # Contributor covers every lab step: lakehouses, OneLake files, notebooks, jobs, pipelines, semantic
    # models, reports and data agents. It cannot change workspace access, settings or the capacity.
    foreach ($participantId in $participantIds) {
        $outcome = Invoke-LabNotFoundRetry {
            Grant-LabWorkspaceRole -WorkspaceId $workspaceId -PrincipalId $participantId -Role $labWorkspaceRole
        }
        Write-LabLog "Workspace role $labWorkspaceRole for ${participantId}: $outcome."
    }

    # Lab 04's optional Airflow step runs the dbt job through a connection that signs in as the workspace
    # identity. Only a workspace Admin can create that identity, so this hook does, with the Contributor role
    # the Airflow job needs and no more. Lab 04's core steps do without it, so a failure only warns.
    try {
        $identityId = Invoke-LabNotFoundRetry { Sync-LabWorkspaceIdentity -WorkspaceId $workspaceId }
        $outcome = Invoke-LabNotFoundRetry {
            Grant-LabWorkspaceRole -WorkspaceId $workspaceId -PrincipalId $identityId -Role Contributor -PrincipalType ServicePrincipal
        }
        Write-LabLog "Workspace identity ${identityId}, role Contributor: $outcome."
    }
    catch {
        Write-Warning ("The workspace identity for Lab 04's optional Airflow step is not ready: $($_.Exception.Message) " +
            'Rerun the deployment to retry it.')
    }

    $regionLabel = [string](Get-LabValue $fabricCapacity 'region')
    if (-not $regionLabel) { $regionLabel = $capacityRegion }

    # Read-only Azure access to their own group only. Lab 06 data access comes from the template.
    Set-LabParticipantAzureAccess -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -ParticipantId $participantIds `
        -ReaderDescription $LabParticipantReaderDescription -OwnResourceGroupName $labResourceGroup
    Write-LabLog 'Participant Azure access: Reader on the resource group only, plus Lab 06 data-plane roles.'
}
catch { $failure = $_ }

if (-not $keepCapacityActive) {
    try {
        if ($null -ne (Get-LabCapacityState -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -Name $capacityName)) {
            Suspend-LabCapacity -SubscriptionId $SubscriptionId -ResourceGroupName $labResourceGroup -Name $capacityName | Out-Null
            Write-LabLog "Capacity '$capacityName' is paused until the organizers activate it."
        }
    }
    catch {
        if ($null -ne $failure) { Write-Warning "Capacity '$capacityName' could not be paused after the failed run: $($_.Exception.Message) Pause it with organizer/Invoke-BootcampLifecycle.ps1." }
        else { throw "The lab is ready but capacity '$capacityName' could not be paused: $($_.Exception.Message) No credentials were published." }
    }
}
if ($null -ne $failure) { throw $failure }

$capacityNote = if ($keepCapacityActive) { 'Dedicated to your workspace and Active. Your organizers pause it after the session.' }
else { 'Dedicated to your workspace. Paused until your organizers activate it for a session.' }
Write-LabLog "Lab ready: workspace '$workspaceName' on capacity '$capacityName' ($labSku, $regionLabel)."

# Dashboard entries, emitted only now that every resource, role and the capacity state are in place.
@{ HackboxCredential = @{ name = 'Fabric workspace'; value = $workspaceName; note = 'Your own workspace for Labs 02, 03 and 04. Use this name wherever a lab says <assigned workspace name>.' } }
@{ HackboxCredential = @{ name = 'Fabric workspace URL'; value = "https://app.fabric.microsoft.com/groups/$workspaceId"; note = 'Open it with your lab account.' } }
@{ HackboxCredential = @{ name = 'Fabric workspace role'; value = $labWorkspaceRole; note = 'Lets you create and run the lab items. Organizers administer the capacity.' } }
@{ HackboxCredential = @{ name = 'Fabric capacity'; value = $capacityName; note = $capacityNote } }
@{ HackboxCredential = @{ name = 'Fabric capacity SKU'; value = $labSku; note = 'Run one Spark workload at a time.' } }
@{ HackboxCredential = @{ name = 'Fabric capacity region'; value = $regionLabel; note = "Azure region $locationUsed." } }
@{ HackboxCredential = @{ name = 'Region'; value = $locationUsed; note = 'Lab 06: region of your Cosmos DB and Foundry accounts.' } }
@{ HackboxCredential = @{ name = 'CosmosAccountName'; value = [string]$outputs['cosmosAccountName']; note = 'Lab 06.' } }
@{ HackboxCredential = @{ name = 'CosmosEndpoint'; value = [string]$outputs['cosmosEndpoint']; note = 'Lab 06. Microsoft Entra access only.' } }
@{ HackboxCredential = @{ name = 'CosmosDatabase'; value = [string]$outputs['cosmosDatabase']; note = 'Lab 06. Containers chats, products and test.' } }
@{ HackboxCredential = @{ name = 'FoundryEndpoint'; value = [string]$outputs['foundryEndpoint']; note = 'Lab 06. Bare host, without /openai.' } }
@{ HackboxCredential = @{ name = 'OpenAIEndpoint'; value = [string]$outputs['openAiEndpoint']; note = 'Lab 06.' } }
@{ HackboxCredential = @{ name = 'ChatDeploymentName'; value = [string]$outputs['chatDeployment']; note = 'Lab 06 chat model.' } }
@{ HackboxCredential = @{ name = 'EmbeddingDeploymentName'; value = [string]$outputs['embeddingDeployment']; note = 'Lab 06 embedding model.' } }
@{ HackboxCredential = @{ name = 'EmbeddingDimensions'; value = [string]$outputs['embeddingDimensions']; note = 'Lab 06 vector size.' } }
if ($DeploymentType -eq 'subscription') {
    @{ HackboxCredential = @{ name = 'Lab Resource Group'; value = $labResourceGroup; note = 'Holds your Fabric capacity and Lab 06 accounts.' } }
}
