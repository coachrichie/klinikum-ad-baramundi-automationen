BeforeAll {
    $audit = Join-Path $PSScriptRoot 'Invoke-DefenderAudit.ps1'
    $config = Join-Path $PSScriptRoot 'baseline.psd1'
    $scope = Join-Path $TestDrive 'scope.csv'
    $inventory = Join-Path $TestDrive 'inventory.csv'
    'DeviceId', 'srv-a.example.invalid' | Set-Content -LiteralPath $scope
}

Describe 'Offline Defender audit' {
    BeforeEach {
        $header = 'DeviceId,CollectedAtUtc,Mode,RealtimeEnabled,SignaturesUpdatedUtc'
        $reference = [DateTimeOffset]::Parse('2026-12-18T12:00:00Z')
    }

    It 'reports both active-mode deviations and ignores servers outside the approved scope' {
        $header, 'SRV-A.example.invalid,2026-12-18T11:00:00Z,Normal,false,2026-12-14T10:00:00Z', 'outside.example.invalid,2026-12-18T11:00:00Z,Normal,true,2026-12-18T10:00:00Z' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        @($result).Count | Should -Be 1
        $result.ProtectionStatus | Should -Be 'RealtimeDisabled'
        $result.SignatureStatus | Should -Be 'Stale'
    }

    It 'requests separate review of passive mode' {
        $header, 'srv-a.example.invalid,2026-12-18T11:00:00Z,Passive,false,2026-12-18T10:00:00Z' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result.ProtectionStatus | Should -Be 'ReviewMode'
        $result.SignatureStatus | Should -Be 'NotAssessed'
    }

    It 'does not treat stale inventory as evidence of protection' {
        $header, 'srv-a.example.invalid,2026-12-16T11:00:00Z,Normal,true,2026-12-16T10:00:00Z' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result.InventoryStatus | Should -Be 'Stale'
        $result.ProtectionStatus | Should -Be 'NotAssessed'
    }

    It 'distinguishes fresh signatures from impossible signature timestamps' {
        $header, 'srv-a.example.invalid,2026-12-18T11:00:00Z,Normal,true,2026-12-18T11:30:00Z' | Set-Content -LiteralPath $inventory
        (& $audit $scope $inventory $config -AsOf $reference).SignatureStatus | Should -Be 'Unknown'
        $header, 'srv-a.example.invalid,2026-12-18T11:00:00Z,Normal,true,2026-12-18T10:00:00Z' | Set-Content -LiteralPath $inventory
        $result = & $audit $scope $inventory $config -AsOf $reference
        $result.SignatureStatus | Should -Be 'Current'
        $result.ProtectionStatus | Should -Be 'RealtimeEnabled'
    }

    It 'reports missing inventory' {
        $header | Set-Content -LiteralPath $inventory
        (& $audit $scope $inventory $config -AsOf $reference).InventoryStatus | Should -Be 'Missing'
    }

    It 'rejects duplicate inventory identifiers' {
        $header, 'srv-a.example.invalid,2026-12-18T11:00:00Z,Normal,true,2026-12-18T10:00:00Z', 'SRV-A.example.invalid,2026-12-18T11:00:00Z,Normal,false,' | Set-Content -LiteralPath $inventory
        { & $audit $scope $inventory $config -AsOf $reference } | Should -Throw '*Duplicate*'
    }
}
