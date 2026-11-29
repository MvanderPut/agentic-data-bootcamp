<#
.SYNOPSIS
    Prepares one subscription before the per-participant labs run.

.DESCRIPTION
    The MicroHack console runs this script once per subscription, after global-event-deploy.ps1 and before
    any deploy-lab.ps1. It registers the resource providers every participant needs (Microsoft.Fabric for the
    F2 capacity, Microsoft.DocumentDB and Microsoft.CognitiveServices for Lab 06) once, so the parallel labs
    do not race on them, and logs the subscription's Fabric capacity-unit quota against the labs it will hold.
    It creates no resources and emits no credentials. Problems are reported as warnings rather than failures:
    a failed shared hook would stop every lab in every subscription, while each deploy-lab.ps1 re-checks the
    providers and fails only its own lab.
#>
param(
    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId,

    [Parameter(Mandatory=$true)]
    [string]$PreferredLocation,

    [Parameter(Mandatory=$false)]
    [string[]]$AllowedEntraUserIds = @()
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'bootcamp-lab-helpers.ps1')

$labSku = 'F2'

Assert-LabCommand -Name @('Update-MhhToken', 'Get-AzContext', 'Get-AzAccessToken')
if ($SubscriptionId -notmatch $LabGuidPattern) { throw "SubscriptionId '$SubscriptionId' is not a subscription ID." }
$context = Get-AzContext
if ($null -eq $context -or $context.Subscription.Id -ne $SubscriptionId) {
    throw "The Az context is not set to subscription $SubscriptionId; hooks never switch context."
}
$regions = @()
$labCount = 0
try {
    $regions = @(ConvertTo-LabRegionList -Value $PreferredLocation)
    $labCount = @(ConvertTo-LabParticipantIdList -Value $AllowedEntraUserIds).Count
}
catch {
    Write-Warning "Unexpected hook input; the quota pre-flight uses what it could read: $($_.Exception.Message)"
}

$fabricRegistered = $false
foreach ($namespace in 'Microsoft.Fabric', 'Microsoft.DocumentDB', 'Microsoft.CognitiveServices') {
    try {
        Wait-LabProviderRegistration -SubscriptionId $SubscriptionId -Namespace $namespace
        Write-LabLog "$namespace is registered in subscription $SubscriptionId."
        if ($namespace -eq 'Microsoft.Fabric') { $fabricRegistered = $true }
    }
    catch {
        Write-Warning "$namespace registration did not complete: $($_.Exception.Message) Each lab re-checks it."
    }
}
if (-not $fabricRegistered) { return }

# Read-only quota pre-flight: every lab needs its own F2 in whichever region it lands.
try {
    $needed = (Get-LabSkuCapacityUnit -SkuName $labSku) * [Math]::Max(1, $labCount)
    $skuRegions = @(Get-LabFabricSkuRegion -SubscriptionId $SubscriptionId -SkuName $labSku)
    foreach ($region in $regions) {
        if ($skuRegions -notcontains $region) {
            Write-Warning "Microsoft.Fabric does not offer $labSku in '$region' for this subscription; the labs skip that region."
            continue
        }
        $quota = Get-LabFabricQuota -SubscriptionId $SubscriptionId -Region $region
        if ($null -eq $quota) {
            Write-Warning "No Fabric capacity-unit quota information for '$region'."
            continue
        }
        Write-LabLog ("Fabric quota in ${region}: limit $($quota.Limit) CU, in use $($quota.Used) CU; " +
            "$labCount lab(s) in this subscription need $needed CU.")
        if ($quota.Limit -lt $needed) {
            Write-Warning ("The Fabric quota in '$region' ($($quota.Limit) CU) is below the $needed CU that $labCount $labSku " +
                'lab(s) need. Labs that do not fit fail or move to the next preferred region: request a Microsoft Fabric ' +
                'quota increase or lower labsPerSubscription.')
        }
    }
}
catch {
    Write-Warning "Fabric quota pre-flight skipped: $($_.Exception.Message)"
}
