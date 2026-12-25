BeforeAll {
    $audit = Join-Path $PSScriptRoot 'Invoke-SecurityLogAudit.ps1'
    $config = Join-Path $PSScriptRoot 'baseline.psd1'
    $scope = Join-Path $TestDrive 'scope.csv'
    $inventory = Join-Path $TestDrive 'inventory.csv'
    'DeviceId', 'srv-a.example.invalid', 'srv-b.example.invalid' | Set-Content -LiteralPath $scope
}

Describe 'Offline Security log capacity audit' {
    BeforeEach {
        $header = 'DeviceId,CollectedAtUtc,MaximumSizeBytes'
        $reference = [DateTimeOffset]::Parse('2026-12-25T12:00:00Z')
    }

    It 'flags values below the target and accepts the boundary' {
        $header, 'SRV-A.example.invalid,2026-12-25T11:00:00Z,67108863', 'srv-b.example.invalid,2026-12-25T11:00:00Z,67108864', 'outside.example.invalid,2026-12-25T11:00:00Z,1' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result.Count | Should -Be 2
        $result[0].Status | Should -Be 'BelowTarget'
        $result[0].MaximumSizeBytes | Should -Be 67108863
        $result[1].Status | Should -Be 'MeetsCapacityTarget'
    }

    It 'flags missing and stale records separately' {
        $header, 'srv-a.example.invalid,2026-12-23T11:00:00Z,67108864' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result[0].Status | Should -Be 'Stale'
        $result[1].Status | Should -Be 'Missing'
    }

    It 'does not evaluate future timestamps or empty capacity' {
        $header, 'srv-a.example.invalid,2026-12-25T13:00:00Z,67108864', 'srv-b.example.invalid,2026-12-25T11:00:00Z,' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result[0].Status | Should -Be 'InvalidTime'
        $result[1].Status | Should -Be 'UnknownCapacity'
    }

    It 'rejects duplicate device identifiers regardless of case' {
        $header, 'srv-a.example.invalid,2026-12-25T11:00:00Z,1', 'SRV-A.example.invalid,2026-12-25T11:00:00Z,67108864' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $config -AsOf $reference } | Should -Throw '*Duplicate*'
    }

    It 'rejects the wrong inventory schema' {
        'DeviceId,CollectedAtUtc' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $config -AsOf $reference } | Should -Throw '*header*'
    }
}
