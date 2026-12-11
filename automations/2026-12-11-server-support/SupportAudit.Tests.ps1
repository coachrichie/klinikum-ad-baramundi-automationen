BeforeAll {
    $audit = Join-Path $PSScriptRoot 'Invoke-SupportAudit.ps1'
    $config = Join-Path $PSScriptRoot 'baseline.psd1'
    $scope = Join-Path $TestDrive 'scope.csv'
    $inventory = Join-Path $TestDrive 'inventory.csv'
    'DeviceId', 'srv-a.example.invalid', 'srv-b.example.invalid' | Set-Content -LiteralPath $scope
}

Describe 'Offline Windows Server lifecycle audit' {
    BeforeEach {
        $header = 'DeviceId,CollectedOn,ProductKey'
        $header, 'SRV-A.example.invalid,2026-12-11,server-2016-standard', 'srv-b.example.invalid,2026-12-11,unmapped', 'outside.example.invalid,2026-12-11,server-2016-standard' | Set-Content -LiteralPath $inventory
    }

    It 'reports only scoped servers and keeps an unmapped release visible' {
        $result = & $audit $scope $inventory $config -AsOf '2026-12-11'
        $result.Count | Should -Be 2
        $result[0].Status | Should -Be 'SupportEnding'
        $result[0].DaysUntilEnd | Should -Be 32
        $result[1].Status | Should -Be 'UnknownProduct'
    }

    It 'distinguishes the last support day from a passed date' {
        $header, 'srv-a.example.invalid,2027-01-12,server-2016-standard', 'srv-b.example.invalid,2027-01-12,server-2016-standard' | Set-Content -LiteralPath $inventory
        (& $audit $scope $inventory $config -AsOf '2027-01-12')[0].Status | Should -Be 'SupportEndsToday'
        (& $audit $scope $inventory $config -AsOf '2027-01-13')[0].Status | Should -Be 'ExtendedSupportEnded'
    }

    It 'distinguishes stale observations from missing observations' {
        $header, 'srv-a.example.invalid,2026-12-01,server-2016-standard' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf '2026-12-11'
        $result[0].Status | Should -Be 'Stale'
        $result[1].Status | Should -Be 'Missing'
    }

    It 'rejects duplicate device identifiers regardless of case' {
        $header, 'srv-a.example.invalid,2026-12-11,server-2016-standard', 'SRV-A.example.invalid,2026-12-11,unmapped' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $config -AsOf '2026-12-11' } | Should -Throw '*Duplicate*'
    }
}
