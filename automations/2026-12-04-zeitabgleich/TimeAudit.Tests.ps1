BeforeAll {
    $script = Join-Path $PSScriptRoot 'Invoke-TimeAudit.ps1'
    $config = Join-Path $PSScriptRoot 'baseline.psd1'
    $scope = Join-Path $TestDrive 'scope.csv'
    $observations = Join-Path $TestDrive 'observations.csv'
    $reference = [DateTimeOffset]::Parse('2026-12-04T12:00:00Z')
    'DeviceId', 'srv-a.example.invalid', 'srv-b.example.invalid' | Set-Content -LiteralPath $scope
}

Describe 'Offline time audit' {
    BeforeEach {
        $header = 'DeviceId,CollectedAtUtc,OffsetMs'
    }

    It 'flags signed offsets by magnitude and ignores unscoped devices' {
        $header, 'SRV-A.example.invalid,2026-12-04T10:00:00Z,-1001', 'srv-b.example.invalid,2026-12-04T10:00:00Z,1000', 'outside.example.invalid,2026-12-04T10:00:00Z,4500' | Set-Content -LiteralPath $observations
        $result = & $script -ScopeCsv $scope -InventoryCsv $observations -ConfigPath $config -AsOf $reference
        $result.Count | Should -Be 2
        $result[0].Status | Should -Be 'OutOfRange'
        $result[0].OffsetMs | Should -Be -1001
        $result[1].Status | Should -Be 'WithinLimit'
    }

    It 'distinguishes an unsuccessful measurement from a missing row' {
        $header, 'srv-a.example.invalid,2026-12-04T10:00:00Z,' | Set-Content -LiteralPath $observations
        $result = & $script -ScopeCsv $scope -InventoryCsv $observations -ConfigPath $config -AsOf $reference
        $result[0].Status | Should -Be 'UnknownOffset'
        $result[1].Status | Should -Be 'Missing'
    }

    It 'rejects stale and future observations as evidence' {
        $header, 'srv-a.example.invalid,2026-12-03T10:00:00Z,0', 'srv-b.example.invalid,2026-12-04T13:00:00Z,0' | Set-Content -LiteralPath $observations
        $result = & $script -ScopeCsv $scope -InventoryCsv $observations -ConfigPath $config -AsOf $reference
        $result[0].Status | Should -Be 'Stale'
        $result[1].Status | Should -Be 'InvalidTime'
    }

    It 'rejects ambiguous duplicate inventory identifiers' {
        $header, 'srv-a.example.invalid,2026-12-04T10:00:00Z,0', 'SRV-A.example.invalid,2026-12-04T11:00:00Z,10' | Set-Content -LiteralPath $observations
        { & $script -ScopeCsv $scope -InventoryCsv $observations -ConfigPath $config -AsOf $reference } | Should -Throw '*Duplicate*'
    }
}
