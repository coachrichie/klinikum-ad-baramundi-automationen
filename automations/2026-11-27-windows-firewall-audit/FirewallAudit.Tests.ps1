BeforeAll {
    $audit = Join-Path $PSScriptRoot 'Invoke-FirewallAudit.ps1'
    $settings = Join-Path $PSScriptRoot 'baseline.psd1'
    $inventory = Join-Path $TestDrive 'inventory.csv'
    $scope = Join-Path $TestDrive 'scope.csv'
    'DeviceId', 'srv-a.example.invalid', 'srv-b.example.invalid' | Set-Content -LiteralPath $scope
    $reference = [DateTimeOffset]::Parse('2026-11-27T12:00:00Z')
}

Describe 'Offline firewall profile audit' {
    BeforeEach {
        $header = 'DeviceId,CollectedAtUtc,DomainEnabled,PrivateEnabled,PublicEnabled'
        $header, 'SRV-A.example.invalid,2026-11-27T10:00:00Z,true,false,unknown', 'srv-c.example.invalid,2026-11-27T10:00:00Z,true,true,true' | Set-Content -LiteralPath $inventory
    }
    It 'reports only scoped devices, distinguishing disabled and unknown profiles from missing devices' {
        $result = & $audit $scope $inventory $settings -AsOf $reference
        $result.Count | Should -Be 6
        ($result | Where-Object { $_.Profile -eq 'Private' -and $_.DeviceId -eq 'srv-a.example.invalid' }).Status | Should -Be 'Disabled'
        ($result | Where-Object Status -eq 'Unknown').Profile | Should -Be 'Public'
        ($result | Where-Object Status -eq 'Enabled').Profile | Should -Be 'Domain'
        @($result | Where-Object Status -eq 'Missing').Count | Should -Be 3
    }
    It 'does not assess observations that are stale or future-dated' {
        $header, 'srv-a.example.invalid,2026-11-20T10:00:00Z,true,true,true', 'srv-b.example.invalid,2026-11-28T10:00:00Z,true,true,true' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $settings -AsOf $reference
        @($result | Where-Object Status -eq 'Stale').Count | Should -Be 3
        @($result | Where-Object Status -eq 'InvalidTime').Count | Should -Be 3
    }
    It 'rejects ambiguous inventory with duplicate identifiers' {
        $header, 'srv-a.example.invalid,2026-11-27T10:00:00Z,true,true,true', 'SRV-A.example.invalid,2026-11-27T11:00:00Z,false,false,false' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $settings -AsOf $reference } | Should -Throw '*Duplicate*'
    }
    It 'rejects an incompatible inventory schema' {
        'DeviceId,CollectedAtUtc', 'srv-a.example.invalid,2026-11-27T10:00:00Z' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $settings -AsOf $reference } | Should -Throw '*header*'
    }
}
