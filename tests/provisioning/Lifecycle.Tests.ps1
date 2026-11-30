BeforeAll {
    . (Join-Path $PSScriptRoot 'FakeCloud.ps1')
    $script:Lifecycle = Join-Path $PSScriptRoot '..' '..' 'labautomation' 'organizer' 'Invoke-BootcampLifecycle.ps1'
    $script:Sub = '00000000-0000-0000-0000-000000000001'
    $global:FakeContextSubscription = $script:Sub

    function Add-FakeCapacity([string]$ResourceGroup, [string]$Name, [string]$State, [string]$EventName = 'Winter Bootcamp Test') {
        Add-FakeResourceGroup $script:Sub $ResourceGroup | Out-Null
        $global:FakeCloud.Capacities[$Name] = @{ Name = $Name; State = $State; Location = 'swedencentral'; FabricId = [guid]::NewGuid().ToString()
            Id = "/subscriptions/$($script:Sub)/resourceGroups/$ResourceGroup/providers/Microsoft.Fabric/capacities/$Name" }
        Add-FakeResource $script:Sub $ResourceGroup 'Microsoft.Fabric/capacities' $Name @{
            bootcamp = 'agentic-data-bootcamp'; 'bootcamp-component' = 'participant-capacity'; 'bootcamp-event' = $EventName }
    }
    function Add-FakeLab05([string]$PostgresState) {
        Add-FakeResourceGroup $script:Sub 'rg-lab05' | Out-Null
        $global:FakeCloud.Postgres['psql-dbai-x'] = @{ Name = 'psql-dbai-x'; State = $PostgresState }
        $global:FakeCloud.SqlDatabases['checkoutdb'] = 'Paused'
        $tags = @{ bootcamp = 'agentic-data-bootcamp'; 'bootcamp-component' = 'lab05-shared'; 'bootcamp-event' = 'Winter Bootcamp Test' }
        Add-FakeResource $script:Sub 'rg-lab05' 'Microsoft.DBforPostgreSQL/flexibleServers' 'psql-dbai-x' $tags
        Add-FakeResource $script:Sub 'rg-lab05' 'Microsoft.Sql/servers/databases' 'sql-dbai/checkoutdb' $tags
    }
    function Invoke-Lifecycle([string]$Action, [hashtable]$Extra = @{}) {
        & $script:Lifecycle -Action $Action -SubscriptionId $script:Sub @Extra
    }
    function Get-ChangeCall { @($global:FakeCloud.Calls | Where-Object { $_ -notmatch '^GET ' }) }
}

Describe 'Organizer lifecycle' {
    BeforeEach {
        New-FakeCloud
        Mock Invoke-WebRequest { Invoke-FakeRequest -Method $Method -Uri $Uri -Body $Body -ContentType $ContentType }
        Mock Start-Sleep {}
        Mock Write-Host {}
        Mock Write-Warning {}
        Add-FakeCapacity 'rg-p1' 'adbf2aaa' 'Paused'
        Add-FakeCapacity 'rg-p2' 'adbf2bbb' 'Paused'
        Add-FakeLab05 'Stopped'
    }

    It 'activates every paused capacity and the stopped PostgreSQL server, and only uses power actions' {
        Add-FakeResourceGroup $script:Sub 'rg-unrelated' | Out-Null
        $global:FakeCloud.Capacities['unrelated'] = @{ Name = 'unrelated'; State = 'Paused'; Location = 'swedencentral' }
        Add-FakeResource $script:Sub 'rg-unrelated' 'Microsoft.Fabric/capacities' 'unrelated' @{ owner = 'another-team' }

        $result = Invoke-Lifecycle 'Activate'

        $global:FakeCloud.Capacities['unrelated'].State | Should -Be 'Paused'
        $global:FakeCloud.Capacities['adbf2aaa'].State | Should -Be 'Active'
        $global:FakeCloud.Capacities['adbf2bbb'].State | Should -Be 'Active'
        $global:FakeCloud.Postgres['psql-dbai-x'].State | Should -Be 'Ready'
        Get-ChangeCall | ForEach-Object { $_ | Should -Match '^POST .*/(resume|start)$' }
        @(Get-ChangeCall).Count | Should -Be 3
        ($result | Where-Object Kind -eq 'Lab05SqlDatabase').Result | Should -Be 'resumes on the first login'
    }

    It 'changes nothing when run again' {
        Invoke-Lifecycle 'Activate' | Out-Null
        $global:FakeCloud.Calls.Clear()

        $result = Invoke-Lifecycle 'Activate'

        Get-ChangeCall | Should -BeNullOrEmpty
        ($result | Where-Object Kind -eq 'FabricCapacity').Result | Should -Be @('unchanged', 'unchanged')
    }

    It 'pauses active capacities and stops PostgreSQL, leaving paused ones untouched' {
        $global:FakeCloud.Capacities['adbf2aaa'].State = 'Active'
        $global:FakeCloud.Postgres['psql-dbai-x'].State = 'Ready'

        Invoke-Lifecycle 'Pause' | Out-Null

        $global:FakeCloud.Capacities['adbf2aaa'].State | Should -Be 'Paused'
        $global:FakeCloud.Postgres['psql-dbai-x'].State | Should -Be 'Stopped'
        @(Get-ChangeCall).Count | Should -Be 2
        @(Get-ChangeCall | Where-Object { $_ -match 'adbf2bbb' }).Count | Should -Be 0
    }

    It 'limits the action to one scope and one event' {
        Add-FakeCapacity 'rg-other' 'adbf2ccc' 'Paused' 'Another Event'

        Invoke-Lifecycle 'Activate' @{ Scope = 'Fabric'; EventName = 'Winter Bootcamp Test' } | Out-Null

        $global:FakeCloud.Capacities['adbf2ccc'].State | Should -Be 'Paused'
        $global:FakeCloud.Postgres['psql-dbai-x'].State | Should -Be 'Stopped'
        $global:FakeCloud.Capacities['adbf2aaa'].State | Should -Be 'Active'
    }

    It 'pauses a capacity that was still resuming once it is Active' {
        $global:FakeCloud.Capacities['adbf2aaa'].State = 'Resuming'
        $global:FakeCloud.Capacities['adbf2aaa'].Then = 'Active'

        Invoke-Lifecycle 'Pause' @{ TimeoutMinutes = 1 } | Out-Null

        $global:FakeCloud.Capacities['adbf2aaa'].State | Should -Be 'Paused'
        @(Get-ChangeCall) | Should -Be @("POST /subscriptions/$($script:Sub)/resourceGroups/rg-p1/providers/Microsoft.Fabric/capacities/adbf2aaa/suspend")
    }

    It 'previews with -WhatIf without changing or waiting for anything' {
        $global:FakeCloud.Capacities['adbf2bbb'].State = 'Resuming'

        $result = Invoke-Lifecycle 'Activate' @{ WhatIf = $true; TimeoutMinutes = 1 }

        Get-ChangeCall | Should -BeNullOrEmpty
        $global:FakeCloud.Capacities['adbf2aaa'].State | Should -Be 'Paused'
        ($result | Where-Object Name -eq 'adbf2bbb').Result | Should -Be 'skipped (WhatIf, state Resuming)'
    }

    It 'reports a participant who regained Owner without changing anything' {
        $participant = '00000000-0000-0000-0000-000000000011'
        $group = "/subscriptions/$($script:Sub)/resourceGroups/rg-p1"
        Add-FakeRoleAssignment $group 'acdd72a7-3385-48ef-bd42-f606fba81ae7' $participant `
            'Agentic Data Bootcamp participant: read-only view of their own lab resources' | Out-Null
        Add-FakeRoleAssignment $group '8e3af657-a8ff-443c-a75c-2fe8c4bcb635' $participant | Out-Null

        { Invoke-Lifecycle 'Status' } | Should -Throw '*need attention*'
        Get-ChangeCall | Should -BeNullOrEmpty
        Should -Invoke Write-Warning -ParameterFilter { $Message -match 'beyond Reader' }
    }
}
