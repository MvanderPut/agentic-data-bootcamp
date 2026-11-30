# In-memory stand-in for the Azure Resource Manager and Fabric REST endpoints the hooks call, plus the
# MicroHack platform helpers and Az cmdlets they use. Dot-source it in BeforeAll; call New-FakeCloud in
# BeforeEach. Every request is recorded in $global:FakeCloud.Calls as "METHOD /path".
# A capacity or PostgreSQL server record with a Then key reports its State once, then moves to Then.

$global:FakeSpObjectId = '00000000-0000-0000-0000-0000000000aa'
$global:FakeOpenAiUserRoleId = '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd'
$global:FakeRegionNames = @{ swedencentral = 'Sweden Central'; northeurope = 'North Europe'; westeurope = 'West Europe' }

function New-FakeCloud {
    param([string[]]$F2Regions = @('swedencentral', 'northeurope', 'westeurope'))
    $global:FakeCloud = @{
        Calls               = [System.Collections.Generic.List[string]]::new()
        Providers           = @{}
        F2Regions           = $F2Regions
        Groups              = @{}
        Capacities          = @{}
        Postgres            = @{}
        Cosmos              = @{}
        SqlDatabases        = @{}
        RoleAssignments     = [System.Collections.Generic.List[hashtable]]::new()
        GroupMembers        = @{}
        Workspaces          = [ordered]@{}
        Deployments         = [System.Collections.Generic.List[hashtable]]::new()
        FailWorkspaceCreate = $false
        FailAfterPostgres   = $false
        FailIdentityProvisioning = $false
        Lab05Parameters     = $null
        Lab05Data           = [System.Collections.Generic.List[hashtable]]::new()
        FabricListDelay     = 0
        ExtraFabricCapacities = [System.Collections.Generic.List[hashtable]]::new()
        StatesAtDeploy      = [System.Collections.Generic.List[string]]::new()
        # MicroHack lab subscriptions are Microsoft-internal.
        QuotaId             = 'Internal_2014-09-01'
    }
}

function ConvertTo-FakeBase64Url([string]$Text) {
    [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text)).TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

function New-FakeResponse([int]$Status, $Body = $null) {
    [pscustomobject]@{
        StatusCode = $Status
        Content    = if ($null -eq $Body) { '' } else { $Body | ConvertTo-Json -Depth 20 }
        Headers    = @{}
    }
}

function Add-FakeResourceGroup([string]$Subscription, [string]$Name, [string]$Location = 'swedencentral') {
    $key = "$Subscription/$Name".ToLowerInvariant()
    if (-not $global:FakeCloud.Groups.ContainsKey($key)) {
        $global:FakeCloud.Groups[$key] = @{ Subscription = $Subscription; Name = $Name; Location = $Location; Resources = [System.Collections.Generic.List[hashtable]]::new() }
    }
    $global:FakeCloud.Groups[$key]
}

function Add-FakeRoleAssignment([string]$Scope, [string]$RoleId, [string]$PrincipalId, [string]$Description = '',
    [string]$Name = ([guid]::NewGuid().ToString()), [string]$PrincipalType = 'User') {
    $subscription = if ($Scope -match '^/subscriptions/([^/]+)') { $Matches[1] } else { '00000000-0000-0000-0000-000000000001' }
    $assignment = @{
        id         = "$Scope/providers/Microsoft.Authorization/roleAssignments/$Name"
        name       = $Name
        properties = @{
            scope            = $Scope
            roleDefinitionId = "/subscriptions/$subscription/providers/Microsoft.Authorization/roleDefinitions/$RoleId"
            principalId      = $PrincipalId
            principalType    = $PrincipalType
            description      = $Description
        }
    }
    $global:FakeCloud.RoleAssignments.Add($assignment)
    $assignment
}

# What the console does before deploy-lab.ps1 for a resourcegroup deployment: an empty group, Owner on it
# and Reader on the subscription for the participant.
function New-FakePlatformLab([string]$Subscription, [string]$ResourceGroup, [string]$Participant, [string]$Location = 'swedencentral') {
    Add-FakeResourceGroup $Subscription $ResourceGroup $Location | Out-Null
    Add-FakeRoleAssignment "/subscriptions/$Subscription/resourceGroups/$ResourceGroup" '8e3af657-a8ff-443c-a75c-2fe8c4bcb635' $Participant | Out-Null
    Add-FakeRoleAssignment "/subscriptions/$Subscription" 'acdd72a7-3385-48ef-bd42-f606fba81ae7' $Participant | Out-Null
}

function Get-FakeScopeRelation([string]$AssignmentScope, [string]$QueryScope) {
    $a = $AssignmentScope.TrimEnd('/').ToLowerInvariant()
    $q = $QueryScope.TrimEnd('/').ToLowerInvariant()
    if ($a -eq $q) { return 'At' }
    if ($a -eq '' -or $a.StartsWith('/providers/microsoft.management/managementgroups/') -or $q.StartsWith("$a/")) { return 'Above' }
    if ($a.StartsWith("$q/")) { return 'Below' }
    return 'Unrelated'
}

# The user plus every group it belongs to, directly or through nested groups.
function Get-FakePrincipalIdentity([string]$PrincipalId) {
    $ids = [System.Collections.Generic.List[string]]::new()
    $ids.Add($PrincipalId)
    do {
        $added = $false
        foreach ($group in @($global:FakeCloud.GroupMembers.Keys)) {
            if (-not $ids.Contains($group) -and @($global:FakeCloud.GroupMembers[$group] | Where-Object { $ids.Contains($_) }).Count -gt 0) {
                $ids.Add($group); $added = $true
            }
        }
    } while ($added)
    $ids
}

function Step-FakeState([hashtable]$Record) {
    $state = $Record.State
    if ($Record['Then']) { $Record.State = $Record['Then']; $Record['Then'] = $null }
    $state
}

function Add-FakeResource([string]$Subscription, [string]$ResourceGroup, [string]$Type, [string]$Name, [hashtable]$Tags) {
    $group = $global:FakeCloud.Groups["$Subscription/$ResourceGroup".ToLowerInvariant()]
    # Nested types interleave type and name segments, as ARM does: servers/s1/databases/d1.
    $typeParts = $Type -split '/'
    $nameParts = $Name -split '/'
    $id = "/subscriptions/$Subscription/resourceGroups/$ResourceGroup/providers/$($typeParts[0])"
    for ($i = 0; $i -lt $nameParts.Count; $i++) { $id += "/$($typeParts[$i + 1])/$($nameParts[$i])" }
    if (-not @($group.Resources | Where-Object { $_.id -eq $id })) {
        $group.Resources.Add(@{ id = $id; name = $Name; type = $Type; location = $group.Location; tags = $Tags })
    }
}

function Invoke-FakeArm([string]$Method, [string]$Path, [hashtable]$Query, $Body) {
    $cloud = $global:FakeCloud
    $p = $Path.TrimEnd('/')
    $lower = $p.ToLowerInvariant()
    if ($lower -match '^/subscriptions/([^/]+)$' -and $Method -eq 'GET') {
        return New-FakeResponse 200 @{ subscriptionId = $Matches[1]; subscriptionPolicies = @{ quotaId = $cloud.QuotaId } }
    }
    if ($lower -match '^/subscriptions/([^/]+)/providers/([^/]+)$' -and $Method -eq 'GET') {
        $namespace = ($p -split '/')[-1]
        $state = if ($cloud.Providers.ContainsKey($namespace)) { $cloud.Providers[$namespace] } else { 'Registered' }
        return New-FakeResponse 200 @{ namespace = $namespace; registrationState = $state }
    }
    if ($lower -match '^/subscriptions/([^/]+)/providers/([^/]+)/register$') {
        $cloud.Providers[($p -split '/')[-2]] = 'Registered'
        return New-FakeResponse 200 @{ registrationState = 'Registered' }
    }
    if ($lower -match '^/subscriptions/[^/]+/providers/microsoft\.fabric/skus$') {
        return New-FakeResponse 200 @{ value = @(@{ name = 'F2'; locations = @($cloud.F2Regions | ForEach-Object { $_ }) }) }
    }
    if ($lower -match '^/subscriptions/[^/]+/providers/microsoft\.fabric/locations/([^/]+)/usages$') {
        if ($Query['api-version'] -ne '2026-09-01-preview') { throw "FakeCloud: Fabric usages is not documented for api-version $($Query['api-version'])." }
        return New-FakeResponse 200 @{ value = @(@{ name = @{ value = 'CapacityQuota' }; limit = 64; currentValue = 0 }) }
    }
    if ($lower -match '^/subscriptions/([^/]+)/providers/microsoft\.documentdb/databaseaccounts$') {
        $accounts = @($cloud.Cosmos.Values | ForEach-Object { @{ id = $_.Id; properties = @{ enableFreeTier = $_.FreeTier } } })
        return New-FakeResponse 200 @{ value = $accounts }
    }
    if ($lower -match '^/subscriptions/([^/]+)/resources$') {
        # Like ARM, return every resource with its tags; a tag filter would drop the tags from the response.
        $subscription = ($p -split '/')[2]
        if ($Query['$filter'] -match 'tagName') { throw 'FakeCloud: ARM omits tags when the resource list is filtered by tag.' }
        $all = @($cloud.Groups.Values | Where-Object { $_.Subscription -eq $subscription } | ForEach-Object { $_.Resources })
        return New-FakeResponse 200 @{ value = $all }
    }
    $roleMarker = '/providers/microsoft.authorization/roleassignments'
    if ($lower.EndsWith($roleMarker) -and $Method -eq 'GET') {
        $scope = $p.Substring(0, $lower.LastIndexOf($roleMarker))
        $filter = [string]$Query['$filter']
        $items = foreach ($assignment in $cloud.RoleAssignments) {
            $relation = Get-FakeScopeRelation $assignment.properties.scope $scope
            if ($relation -eq 'Unrelated') { continue }
            if ($filter -match "^assignedTo\('([^']+)'\)$") {
                # At, above and below the scope; directly or through group membership, transitively.
                if ($assignment.properties.principalId -notin @(Get-FakePrincipalIdentity $Matches[1])) { continue }
            }
            elseif ($filter -eq 'atScope()') {
                if ($relation -notin 'At', 'Above') { continue }
            }
            elseif ($filter) { throw "FakeCloud: unsupported role assignment filter '$filter'." }
            $assignment
        }
        return New-FakeResponse 200 @{ value = @($items) }
    }
    if ($lower.Contains("$roleMarker/")) {
        $scope = $p.Substring(0, $lower.LastIndexOf($roleMarker))
        $name = ($p -split '/')[-1]
        $existing = @($cloud.RoleAssignments | Where-Object { $_.id.ToLowerInvariant() -eq $lower })
        if ($Method -eq 'DELETE') {
            foreach ($item in $existing) { [void]$cloud.RoleAssignments.Remove($item) }
            return New-FakeResponse $(if ($existing) { 200 } else { 204 })
        }
        if ($Method -eq 'PUT') {
            $roleId = ($Body.properties.roleDefinitionId -split '/')[-1]
            if ($existing) { return New-FakeResponse 201 $existing[0] }
            $duplicate = @($cloud.RoleAssignments | Where-Object {
                    $_.properties.scope.ToLowerInvariant() -eq $scope.ToLowerInvariant() -and
                    $_.properties.principalId -eq $Body.properties.principalId -and
                    ($_.properties.roleDefinitionId -split '/')[-1] -eq $roleId
                })
            if ($duplicate) { return New-FakeResponse 409 @{ error = @{ code = 'RoleAssignmentExists'; message = 'exists' } } }
            return New-FakeResponse 201 (Add-FakeRoleAssignment $scope $roleId $Body.properties.principalId $Body.properties.description $name)
        }
    }
    if ($lower -match '^/subscriptions/([^/]+)/resourcegroups/([^/]+)$' -and $Method -eq 'GET') {
        $group = $cloud.Groups[($lower -replace '^/subscriptions/([^/]+)/resourcegroups/([^/]+)$', '$1/$2')]
        if (-not $group) { return New-FakeResponse 404 @{ error = @{ code = 'ResourceGroupNotFound' } } }
        return New-FakeResponse 200 @{ name = $group.Name; location = $group.Location }
    }
    if ($lower -match '^/subscriptions/([^/]+)/resourcegroups/([^/]+)/resources$') {
        $group = $cloud.Groups[($lower -replace '^/subscriptions/([^/]+)/resourcegroups/([^/]+)/resources$', '$1/$2')]
        return New-FakeResponse 200 @{ value = @(if ($group) { $group.Resources }) }
    }
    if ($lower -match '/providers/microsoft\.fabric/capacities/([^/]+)(/(suspend|resume))?$') {
        $action = $Matches[3]
        $capacity = $cloud.Capacities[$Matches[1]]
        if (-not $capacity) { return New-FakeResponse 404 @{ error = @{ code = 'ResourceNotFound' } } }
        if ($action -eq 'suspend') { $capacity.State = 'Paused'; return New-FakeResponse 202 }
        if ($action -eq 'resume') { $capacity.State = 'Active'; return New-FakeResponse 202 }
        return New-FakeResponse 200 @{
            id = $capacity.Id; name = $capacity.Name; location = $capacity.Location
            properties = @{ state = (Step-FakeState $capacity); provisioningState = 'Succeeded' }
        }
    }
    if ($lower -match '/providers/microsoft\.dbforpostgresql/flexibleservers/([^/]+)(/(start|stop))?$') {
        $action = $Matches[3]
        $server = $cloud.Postgres[$Matches[1]]
        if (-not $server) { return New-FakeResponse 404 @{ error = @{ code = 'ResourceNotFound' } } }
        if ($action -eq 'start') { $server.State = 'Ready'; return New-FakeResponse 202 }
        if ($action -eq 'stop') { $server.State = 'Stopped'; return New-FakeResponse 202 }
        return New-FakeResponse 200 @{ name = $server.Name; properties = @{ state = (Step-FakeState $server) } }
    }
    if ($lower -match '/providers/microsoft\.documentdb/databaseaccounts/([^/]+)$') {
        $account = $cloud.Cosmos[$Matches[1]]
        return New-FakeResponse 200 @{ id = $account.Id; properties = @{ enableFreeTier = $account.FreeTier } }
    }
    if ($lower -match '/providers/microsoft\.sql/servers/([^/]+)/databases/([^/]+)$') {
        return New-FakeResponse 200 @{ properties = @{ status = $cloud.SqlDatabases[$Matches[2]] } }
    }
    throw "FakeCloud: unhandled ARM request $Method $Path"
}

function Get-FakeWorkspaceJson($Workspace) {
    $json = @{ id = $Workspace.Id; displayName = $Workspace.DisplayName; type = 'Workspace'; capacityId = $Workspace.CapacityId; capacityAssignmentProgress = 'Completed' }
    if ($Workspace['IdentityId']) { $json.workspaceIdentity = @{ applicationId = [guid]::NewGuid().ToString(); servicePrincipalId = $Workspace.IdentityId } }
    $json
}

function Invoke-FakeFabric([string]$Method, [string]$Path, $Body) {
    $cloud = $global:FakeCloud
    if ($Path -eq '/v1/capacities') {
        # FabricListDelay: how many more list calls miss the ARM capacities, as right after their creation.
        $listed = $cloud.FabricListDelay -le 0
        if (-not $listed) { $cloud.FabricListDelay-- }
        $items = @(if ($listed) {
                foreach ($capacity in $cloud.Capacities.Values) {
                    @{ id = $capacity.FabricId; displayName = $capacity.Name; sku = $(if ($capacity['Sku']) { $capacity.Sku } else { 'F2' })
                        region = $global:FakeRegionNames[$capacity.Location]
                        state = $(if ($capacity.State -eq 'Active') { 'Active' } else { 'Inactive' }) }
                }
            }) + @($cloud.ExtraFabricCapacities)
        return New-FakeResponse 200 @{ value = $items }
    }
    if ($Path -eq '/v1/workspaces' -and $Method -eq 'GET') {
        return New-FakeResponse 200 @{ value = @($cloud.Workspaces.Values | ForEach-Object { Get-FakeWorkspaceJson $_ }) }
    }
    if ($Path -eq '/v1/workspaces' -and $Method -eq 'POST') {
        if ($cloud.FailWorkspaceCreate) { return New-FakeResponse 403 @{ errorCode = 'Unauthorized'; message = 'no' } }
        $id = [guid]::NewGuid().ToString()
        $cloud.Workspaces[$id] = @{ Id = $id; DisplayName = $Body.displayName; CapacityId = $Body.capacityId; Runtime = '2.0'
            Roles = [System.Collections.Generic.List[hashtable]]::new() }
        return New-FakeResponse 201 @{ id = $id; displayName = $Body.displayName }
    }
    if ($Path -match '^/v1/workspaces/([^/]+)$') { return New-FakeResponse 200 (Get-FakeWorkspaceJson $cloud.Workspaces[$Matches[1]]) }
    if ($Path -match '^/v1/workspaces/([^/]+)/provisionIdentity$' -and $Method -eq 'POST') {
        if ($cloud.FailIdentityProvisioning) { return New-FakeResponse 403 @{ errorCode = 'InsufficientPrivileges'; message = 'no' } }
        $workspace = $cloud.Workspaces[$Matches[1]]
        if ($workspace['IdentityId']) { return New-FakeResponse 400 @{ errorCode = 'WorkspaceIdentityAlreadyExists'; message = 'exists' } }
        $workspace.IdentityId = [guid]::NewGuid().ToString()
        return New-FakeResponse 200 @{ applicationId = [guid]::NewGuid().ToString(); servicePrincipalId = $workspace.IdentityId }
    }
    if ($Path -match '^/v1/workspaces/([^/]+)/assignToCapacity$') {
        $cloud.Workspaces[$Matches[1]].CapacityId = $Body.capacityId
        return New-FakeResponse 200
    }
    if ($Path -match '^/v1/workspaces/([^/]+)/spark/settings$') {
        $workspace = $cloud.Workspaces[$Matches[1]]
        if ($Method -eq 'PATCH') { $workspace.Runtime = $Body.environment.runtimeVersion; return New-FakeResponse 200 }
        return New-FakeResponse 200 @{ environment = @{ runtimeVersion = $workspace.Runtime } }
    }
    if ($Path -match '^/v1/workspaces/([^/]+)/roleAssignments$') {
        $workspace = $cloud.Workspaces[$Matches[1]]
        if ($Method -eq 'POST') {
            $workspace.Roles.Add(@{ id = [guid]::NewGuid().ToString(); principal = $Body.principal; role = $Body.role })
            return New-FakeResponse 201
        }
        return New-FakeResponse 200 @{ value = @($workspace.Roles) }
    }
    throw "FakeCloud: unhandled Fabric request $Method $Path"
}

function Invoke-FakeRequest {
    param([string]$Method, [string]$Uri, $Body, [string]$ContentType)
    $Method = $Method.ToUpperInvariant()
    $parsed = [uri]$Uri
    $path = [uri]::UnescapeDataString($parsed.AbsolutePath)
    $query = @{}
    foreach ($pair in $parsed.Query.TrimStart('?') -split '&') {
        if (-not $pair) { continue }
        $key, $value = $pair -split '=', 2
        $query[[uri]::UnescapeDataString($key)] = [uri]::UnescapeDataString([string]$value)
    }
    $global:FakeCloud.Calls.Add("$Method $path")
    if ($Method -in 'POST', 'PUT', 'PATCH' -and $ContentType -notlike 'application/json*') {
        # PowerShell sends an empty POST as a form post unless told otherwise; PostgreSQL rejects that.
        return New-FakeResponse 415 @{ error = @{ code = 'UnsupportedMediaType'; message = "Unsupported media type '$ContentType'." } }
    }
    $parsedBody = if ($Body) { $Body | ConvertFrom-Json -AsHashtable } else { $null }
    if ($parsed.Host -eq 'management.azure.com') { return Invoke-FakeArm $Method $path $query $parsedBody }
    if ($parsed.Host -eq 'api.fabric.microsoft.com') { return Invoke-FakeFabric $Method $path $parsedBody }
    throw "FakeCloud: unexpected host $($parsed.Host)"
}

function Invoke-FakeTemplate([string]$ResourceGroupName, [string]$TemplateFile, [hashtable]$Parameters) {
    $cloud = $global:FakeCloud
    $sub = $global:FakeContextSubscription
    $group = $cloud.Groups["$sub/$ResourceGroupName".ToLowerInvariant()]
    if ((Split-Path $TemplateFile -Leaf) -eq 'participant.bicep') {
        $name = $Parameters.capacityName
        $existing = $cloud.Capacities[$name]
        $cloud.StatesAtDeploy.Add($(if ($existing) { $existing.State } else { 'new' }))
        if ($existing -and $existing.State -ne 'Active') { throw "FakeCloud: capacity '$name' is $($existing.State); ARM rejects the update." }
        if (-not $existing) {
            $cloud.Capacities[$name] = @{ Name = $name; Id = "/subscriptions/$sub/resourceGroups/$ResourceGroupName/providers/Microsoft.Fabric/capacities/$name"
                Location = $group.Location; State = 'Active'; FabricId = [guid]::NewGuid().ToString(); Admins = $Parameters.capacityAdministrators }
        }
        $capacityTags = @{} + $Parameters.tags
        $capacityTags['bootcamp-component'] = 'participant-capacity'
        Add-FakeResource $sub $ResourceGroupName 'Microsoft.Fabric/capacities' $name $capacityTags
        # Like the template: names end with the participant number, and existing accounts keep theirs.
        $suffix = if ($Parameters.lab06ParticipantNumber) { "fakehash-$($Parameters.lab06ParticipantNumber)" } else { $ResourceGroupName.ToLowerInvariant() }
        $account = if ($Parameters.lab06ExistingCosmosAccountName) { $Parameters.lab06ExistingCosmosAccountName } else { "cosmosdb-$suffix" }
        $foundryName = if ($Parameters.lab06ExistingFoundryAccountName) { $Parameters.lab06ExistingFoundryAccountName } else { "foundry-$suffix" }
        Add-FakeResource $sub $ResourceGroupName 'Microsoft.DocumentDB/databaseAccounts' $account @{ 'bootcamp-component' = 'lab06' }
        Add-FakeResource $sub $ResourceGroupName 'Microsoft.CognitiveServices/accounts' $foundryName @{ 'bootcamp-component' = 'lab06' }
        # The template's only Azure RBAC grant: model access on the participant's own Foundry account.
        $foundry = "/subscriptions/$sub/resourceGroups/$ResourceGroupName/providers/Microsoft.CognitiveServices/accounts/$foundryName"
        foreach ($principalId in @($Parameters.participantObjectIds)) {
            if (-not @($cloud.RoleAssignments | Where-Object { $_.properties.scope -eq $foundry -and $_.properties.principalId -eq $principalId })) {
                Add-FakeRoleAssignment $foundry $global:FakeOpenAiUserRoleId $principalId | Out-Null
            }
        }
        return @{
            capacityName = $name; capacityResourceId = $cloud.Capacities[$name].Id; capacityLocation = $group.Location
            cosmosAccountName = $account; cosmosEndpoint = "https://$account.documents.azure.com:443/"; cosmosDatabase = 'cosmosbc'
            foundryEndpoint = "https://$foundryName.services.ai.azure.com"; openAiEndpoint = "https://$foundryName.openai.azure.com/"
            chatDeployment = 'gpt-5.4-mini'; embeddingDeployment = 'text-embedding-3-small'; embeddingDimensions = 1536
        }
    }
    $cloud.Lab05Parameters = $Parameters
    if ($Parameters.cosmosFreeTier -and $cloud.QuotaId -like 'Internal*') { throw 'FakeCloud: Free tier is not supported for Internal subscriptions.' }
    $server = 'psql-dbai-' + $ResourceGroupName.ToLowerInvariant()
    $existing = $cloud.Postgres[$server]
    $cloud.StatesAtDeploy.Add($(if ($existing) { $existing.State } else { 'new' }))
    if ($existing -and $existing.State -ne 'Ready') { throw "FakeCloud: PostgreSQL '$server' is $($existing.State); ARM rejects the update." }
    if (-not $existing) { $cloud.Postgres[$server] = @{ Name = $server; State = 'Ready' } }
    $tags = @{} + $Parameters.tags
    $tags['bootcamp-component'] = 'lab05-shared'
    Add-FakeResource $sub $ResourceGroupName 'Microsoft.DBforPostgreSQL/flexibleServers' $server $tags
    if ($cloud.FailAfterPostgres) { throw 'FakeCloud: the deployment failed after creating PostgreSQL.' }
    $cosmos = 'cosmos-dbai-' + $ResourceGroupName.ToLowerInvariant()
    if (-not $cloud.Cosmos[$cosmos]) {
        $cloud.Cosmos[$cosmos] = @{ Id = "/subscriptions/$sub/resourceGroups/$ResourceGroupName/providers/Microsoft.DocumentDB/databaseAccounts/$cosmos"; FreeTier = $Parameters.cosmosFreeTier }
    }
    $cloud.SqlDatabases['checkoutdb'] = 'Paused'
    Add-FakeResource $sub $ResourceGroupName 'Microsoft.DocumentDB/databaseAccounts' $cosmos $tags
    Add-FakeResource $sub $ResourceGroupName 'Microsoft.Sql/servers/databases' 'sql-dbai/checkoutdb' $tags
    @{
        sqlServerFqdn = 'sql-dbai.database.windows.net'; sqlServerName = 'sql-dbai'; sqlDatabaseName = 'checkoutdb'
        postgresServerFqdn = "$server.postgres.database.azure.com"; postgresServerName = $server; postgresDatabaseName = 'checkout'
        cosmosEndpoint = "https://$cosmos.documents.azure.com:443/"; cosmosAccountName = $cosmos; cosmosDatabaseName = 'checkout'
        cosmosContainerThroughput = 400; tenantId = '99999999-9999-9999-9999-999999999999'
    }
}

function Get-FakeParticipantRole([string]$PrincipalId) {
    foreach ($assignment in $global:FakeCloud.RoleAssignments) {
        if ($assignment.properties.principalId -ne $PrincipalId) { continue }
        [pscustomobject]@{ Scope = $assignment.properties.scope; Role = ($assignment.properties.roleDefinitionId -split '/')[-1] }
    }
}

# ---- Platform helpers and Az cmdlets (the platform supplies these; Az need not be installed locally).
function global:Get-AzContext { [pscustomobject]@{ Subscription = [pscustomobject]@{ Id = $global:FakeContextSubscription } } }
function global:Get-AzAccessToken {
    param($ResourceUrl, $ErrorAction, $WarningAction)
    $payload = ConvertTo-FakeBase64Url ('{"oid":"' + $global:FakeSpObjectId + '","appid":"11111111-2222-3333-4444-555555555555"}')
    [pscustomobject]@{ Token = "e30.$payload.signature" }
}
function global:Update-MhhToken { @{ Mode = 'test' } }
# The Lab 05 data plane (SQL, PostgreSQL and Cosmos DB sign-ins) is out of reach of a fake ARM: tests mock this
# entry point of lab05-data-helpers.ps1, which a stub must exist for before Pester can mock it.
function global:Initialize-Lab05Data { param($SubscriptionId, $ResourceGroupName, $Outputs, $Administrator, $Participants) }
function global:Get-MhhGroupName { param($EventId) [pscustomobject]@{ GroupName = 'mhh-event-hash'; DisplayName = 'Winter Bootcamp Test' } }
function global:Get-MhhStableHash {
    param([Parameter(Position = 0)][string[]]$Value, [int]$Length = 24)
    $text = (@($Value | ForEach-Object { $_.Trim().ToLowerInvariant() }) | Sort-Object) -join '|'
    (-join ([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($text)) | ForEach-Object { $_.ToString('x2') })).Substring(0, $Length)
}
function global:Get-MhhLabUser {
    param([Alias('Id', 'ObjectId')][string[]]$UserId)
    foreach ($id in $UserId) { [pscustomobject]@{ Id = $id; UserPrincipalName = "user-$($id.Substring(30))@contoso.example"; ShortName = "user-$($id.Substring(30))" } }
}
function global:Invoke-MhhDeploymentWithRegionFallback {
    param($PreferredLocations, $ResourceGroupName, $RgOwnerEntraObjectIds, $TemplateFile, $TemplateParameterObject,
        $DeploymentNamePrefix, [hashtable]$Tag)
    $global:FakeCloud.Deployments.Add(@{ Kind = 'RegionFallback'; Bound = @($PSBoundParameters.Keys); Regions = @($PreferredLocations); Parameters = $TemplateParameterObject })
    $location = @($PreferredLocations)[0]
    Add-FakeResourceGroup $global:FakeContextSubscription $ResourceGroupName $location | Out-Null
    $outputs = Invoke-FakeTemplate -ResourceGroupName $ResourceGroupName -TemplateFile $TemplateFile -Parameters $TemplateParameterObject
    @{ Success = $true; LocationUsed = $location; Outputs = $outputs }
}
function global:New-AzResourceGroupDeployment {
    param($Name, $ResourceGroupName, $TemplateFile, $TemplateParameterObject, $Mode, $ErrorAction)
    $global:FakeCloud.Deployments.Add(@{ Kind = 'InPlace'; Bound = @($PSBoundParameters.Keys); Regions = @(); Parameters = $TemplateParameterObject })
    $outputs = Invoke-FakeTemplate -ResourceGroupName $ResourceGroupName -TemplateFile $TemplateFile -Parameters $TemplateParameterObject
    $wrapped = @{}
    foreach ($key in $outputs.Keys) { $wrapped[$key] = [pscustomobject]@{ Value = $outputs[$key] } }
    [pscustomobject]@{ ProvisioningState = 'Succeeded'; Outputs = $wrapped }
}
