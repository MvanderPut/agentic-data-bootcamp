#Requires -Version 7.2
<#
.SYNOPSIS
    Organizer lifecycle for the bootcamp: show, activate or pause the paid compute that Lab 00 provisioned.

.DESCRIPTION
    Status    Shows every participant F2 capacity and the Lab 05 PostgreSQL server and SQL database, and
              audits that participants hold no Azure role beyond Reader on their own resource group.
    Activate  Resumes paused participant F2 capacities and starts the stopped Lab 05 PostgreSQL server.
    Pause     Pauses active participant F2 capacities and stops the running Lab 05 PostgreSQL server.

    It only acts on existing resources that the console hooks tagged bootcamp=agentic-data-bootcamp. It never
    creates, resizes, reassigns or deletes anything, and a second run changes nothing: resources already in
    the requested state are skipped. Every request is sent first and then all resources are polled together,
    so a whole cohort is activated in minutes. Use -WhatIf to preview.

    What pausing does and does not save (vendor behavior, checked November 2026):
    - A paused Fabric capacity bills no capacity compute; OneLake storage of the workspace items still bills.
      Nothing in a workspace on a paused capacity can run, and Fabric does not resume it by itself.
    - A stopped PostgreSQL flexible server bills storage and backups, not compute. Azure starts it again
      automatically after seven days stopped: run Pause again if the session is further away.
    - Azure SQL Database serverless pauses itself after its auto-pause delay without connections (60 minutes
      here) and resumes on the next login; there is nothing to start or stop.
    - Cosmos DB accounts (Lab 05 provisioned throughput, Lab 06 serverless) and Foundry deployments cannot be
      paused: Lab 05 uses the free tier when the subscription allows it, Lab 06 bills only what is used.

    Sign in first with Connect-AzAccount as an organizer who can read role assignments and has Contributor
    (or another role with the capacity suspend/resume and PostgreSQL start/stop actions) on the event's
    subscriptions.

.EXAMPLE
    ./Invoke-BootcampLifecycle.ps1 -Action Status -SubscriptionId 11111111-1111-1111-1111-111111111111, 22222222-2222-2222-2222-222222222222
.EXAMPLE
    ./Invoke-BootcampLifecycle.ps1 -Action Activate -SubscriptionId $subs
.EXAMPLE
    ./Invoke-BootcampLifecycle.ps1 -Action Pause -Scope Lab05 -SubscriptionId $subs -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Status', 'Activate', 'Pause')]
    [string]$Action,

    [ValidateSet('All', 'Fabric', 'Lab05')]
    [string]$Scope = 'All',

    # Event subscriptions; defaults to the current Az context's subscription.
    [string[]]$SubscriptionId = @(),

    # Optional filter on the bootcamp-event or bootcamp-event-id tag, for subscriptions shared by several events.
    [string]$EventName = '',

    [ValidateRange(1, 240)]
    [int]$TimeoutMinutes = 30
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'bootcamp-lab-helpers.ps1')

if (-not (Get-Command -Name Get-AzAccessToken -ErrorAction SilentlyContinue)) {
    throw 'Install the Az.Accounts module and sign in with Connect-AzAccount first.'
}
$subscriptions = @($SubscriptionId | ForEach-Object { ([string]$_) -split ',' } | ForEach-Object { $_.Trim() } |
        Where-Object { $_ } | Select-Object -Unique)
if ($subscriptions.Count -eq 0) {
    $context = Get-AzContext
    if ($null -eq $context -or -not $context.Subscription) { throw 'Pass -SubscriptionId or select a subscription with Set-AzContext.' }
    $subscriptions = @([string]$context.Subscription.Id)
}
foreach ($subscription in $subscriptions) {
    if ($subscription -notmatch $LabGuidPattern) { throw "'$subscription' is not a subscription ID." }
}

function Get-BootcampTarget {
    foreach ($subscription in $subscriptions) {
        foreach ($resource in @(Get-LabTaggedResource -SubscriptionId $subscription)) {
            $tags = Get-LabValue $resource 'tags'
            if ($EventName -and [string](Get-LabValue $tags 'bootcamp-event') -ne $EventName -and
                [string](Get-LabValue $tags 'bootcamp-event-id') -ne $EventName) { continue }
            $component = [string](Get-LabValue $tags 'bootcamp-component')
            $type = [string](Get-LabValue $resource 'type')
            $kind = switch ("$type|$component") {
                'Microsoft.Fabric/capacities|participant-capacity' { 'FabricCapacity' }
                'Microsoft.DBforPostgreSQL/flexibleServers|lab05-shared' { 'Lab05PostgreSQL' }
                'Microsoft.Sql/servers/databases|lab05-shared' { 'Lab05SqlDatabase' }
                default { $null }
            }
            if (-not $kind) { continue }
            if ($Scope -eq 'Fabric' -and $kind -ne 'FabricCapacity') { continue }
            if ($Scope -eq 'Lab05' -and $kind -eq 'FabricCapacity') { continue }
            $id = [string](Get-LabValue $resource 'id')
            $segments = $id.Trim('/') -split '/'
            [pscustomobject]@{
                Kind           = $kind
                SubscriptionId = $subscription
                ResourceGroup  = $segments[3]
                Name           = $segments[-1]
                Server         = if ($kind -eq 'Lab05SqlDatabase') { $segments[-3] } else { $null }
                Id             = $id
                State          = $null
                Result         = $null
            }
        }
    }
}

function Get-TargetState([object]$Target) {
    switch ($Target.Kind) {
        'FabricCapacity' {
            return Get-LabCapacityState -SubscriptionId $Target.SubscriptionId -ResourceGroupName $Target.ResourceGroup -Name $Target.Name
        }
        'Lab05PostgreSQL' {
            $server = Get-LabPostgresServer -SubscriptionId $Target.SubscriptionId -ResourceGroupName $Target.ResourceGroup -Name $Target.Name
            return [string](Get-LabValue (Get-LabValue $server 'properties') 'state')
        }
        'Lab05SqlDatabase' {
            $database = (Invoke-LabRestRequest -Audience Arm -Uri "$($Target.Id)?api-version=$LabSqlApiVersion").Body
            return [string](Get-LabValue (Get-LabValue $database 'properties') 'status')
        }
    }
}

# Desired state, the state that triggers a request, and the request for each kind and action.
$plan = @{
    'Activate|FabricCapacity'  = @{ Desired = 'Active'; Trigger = @('Paused', 'Suspended'); Path = 'resume'; Api = $LabFabricArmApiVersion }
    'Pause|FabricCapacity'     = @{ Desired = 'Paused'; Trigger = @('Active'); Path = 'suspend'; Api = $LabFabricArmApiVersion }
    'Activate|Lab05PostgreSQL' = @{ Desired = 'Ready'; Trigger = @('Stopped'); Path = 'start'; Api = $LabPostgresApiVersion }
    'Pause|Lab05PostgreSQL'    = @{ Desired = 'Stopped'; Trigger = @('Ready'); Path = 'stop'; Api = $LabPostgresApiVersion }
}

$targets = @(Get-BootcampTarget)
if ($targets.Count -eq 0) {
    Write-Warning "No bootcamp resources found in $($subscriptions -join ', ')$(if ($EventName) { " for event '$EventName'" }). Nothing to do."
    return
}
foreach ($target in $targets) { $target.State = Get-TargetState $target }

$failures = 0
if ($Action -ne 'Status') {
    $pending = [System.Collections.Generic.List[object]]::new()
    foreach ($target in $targets) {
        $step = $plan["$Action|$($target.Kind)"]
        if ($null -eq $step) {
            $target.Result = if ($Action -eq 'Pause') { 'pauses itself without connections' } else { 'resumes on the first login' }
            continue
        }
        if ($target.State -eq $step.Desired) { $target.Result = 'unchanged'; continue }
        $pending.Add([pscustomobject]@{ Target = $target; Step = $step; Requested = $false })
    }

    # Send each request once the resource is in a state that accepts it, for example after a capacity
    # that was still Resuming has become Active, then wait for every resource together.
    $deadline = [DateTimeOffset]::UtcNow.AddMinutes($TimeoutMinutes)
    $firstPass = $true
    while ($pending.Count -gt 0) {
        foreach ($item in @($pending)) {
            $target = $item.Target
            if (-not $firstPass) { $target.State = Get-TargetState $target }
            if ($target.State -eq $item.Step.Desired) {
                $target.Result = 'done'
                [void]$pending.Remove($item)
                continue
            }
            if ($target.State -in 'Failed', 'Disabled', 'Deleting', 'Dropping') {
                $target.Result = "failed: state $($target.State)"
                $failures++
                [void]$pending.Remove($item)
                continue
            }
            if ($item.Requested) { continue }
            if ($target.State -notin $item.Step.Trigger) {
                if ($WhatIfPreference) { $target.Result = "skipped (WhatIf, state $($target.State))"; [void]$pending.Remove($item) }
                else { $target.Result = "waiting (was $($target.State))" }
                continue
            }
            if (-not $PSCmdlet.ShouldProcess("$($target.Kind) $($target.Name)", $item.Step.Path)) {
                $target.Result = 'skipped (WhatIf)'
                [void]$pending.Remove($item)
                continue
            }
            try {
                Invoke-LabRestRequest -Audience Arm -Method POST -Uri "$($target.Id)/$($item.Step.Path)?api-version=$($item.Step.Api)" | Out-Null
                $item.Requested = $true
                $target.Result = "$($item.Step.Path) requested"
            }
            catch {
                $target.Result = "failed: $($_.Exception.Message)"
                $failures++
                [void]$pending.Remove($item)
            }
        }
        $firstPass = $false
        if ($pending.Count -eq 0) { break }
        if ([DateTimeOffset]::UtcNow -ge $deadline) {
            foreach ($item in $pending) { $item.Target.Result = "timed out in state $($item.Target.State)"; $failures++ }
            break
        }
        Start-Sleep -Seconds 20
    }
}

$targets | Sort-Object Kind, SubscriptionId, ResourceGroup, Name |
    Select-Object Kind, State, Result, Name, ResourceGroup, SubscriptionId

if ($Action -eq 'Status' -and $Scope -ne 'Lab05') {
    # Participants are the principals holding the hook's Reader assignment on their own resource group.
    $violations = foreach ($capacity in @($targets | Where-Object Kind -eq 'FabricCapacity')) {
        $groupScope = "/subscriptions/$($capacity.SubscriptionId)/resourceGroups/$($capacity.ResourceGroup)"
        $readers = @(Get-LabRestCollection -Audience Arm -Uri "$groupScope/providers/Microsoft.Authorization/roleAssignments?api-version=$LabRoleAssignmentApiVersion&`$filter=atScope()" |
                Where-Object { [string](Get-LabValue (Get-LabValue $_ 'properties') 'description') -eq $LabParticipantReaderDescription })
        foreach ($participant in @($readers | ForEach-Object { [string](Get-LabValue (Get-LabValue $_ 'properties') 'principalId') } | Select-Object -Unique)) {
            Get-LabParticipantAccessViolation -SubscriptionId $capacity.SubscriptionId -PrincipalId $participant -OwnGroupScope @($groupScope) |
                Select-Object @{ n = 'Participant'; e = { $participant } }, Role, Scope, Through
        }
    }
    if (@($violations).Count -gt 0) {
        Write-Warning 'Participants hold Azure roles beyond Reader on their own resource group. Rerun the console deployment for those labs, or remove the roles:'
        $violations | Format-Table -AutoSize | Out-String | Write-Warning
        $failures++
    }
    else {
        Write-Information 'Participant Azure access: Reader on their own resource group only.' -InformationAction Continue
    }
}

if ($failures -gt 0) { throw "$failures resource(s) or check(s) need attention; see the table above." }
