[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][string] $ScopeCsv,
    [Parameter(Mandatory, Position = 1)][string] $InventoryCsv,
    [Parameter(Mandatory, Position = 2)][string] $ConfigPath,
    [DateTimeOffset] $AsOf = [DateTimeOffset]::UtcNow
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Import-IndexedAuditCsv {
    param([string] $Path, [string] $Header)

    $firstLine = Get-Content -LiteralPath $Path -Encoding UTF8 -TotalCount 1
    $quoted = '"' + ($Header -replace ',', '","') + '"'
    if ($firstLine -ne $Header -and $firstLine -ne $quoted) {
        throw "Unexpected CSV header. Expected: $Header"
    }

    $index = @{}
    foreach ($row in (Import-Csv -LiteralPath $Path -Encoding UTF8)) {
        $id = ([string] $row.DeviceId).Trim()
        if ($id -notmatch '^[a-z0-9][a-z0-9.-]{0,252}$') { throw 'Invalid DeviceId.' }
        if ($index.ContainsKey($id)) { throw 'Duplicate DeviceId in CSV.' }
        $index[$id] = $row
    }
    return $index
}

function ConvertFrom-AuditTimestamp {
    param([string] $Value)

    $timestamp = [DateTimeOffset]::MinValue
    $culture = [Globalization.CultureInfo]::InvariantCulture
    if ([DateTimeOffset]::TryParseExact($Value, "yyyy-MM-ddTHH:mm:ss'Z'", $culture,
            [Globalization.DateTimeStyles]::AssumeUniversal, [ref] $timestamp)) {
        return $timestamp
    }
}

$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
foreach ($key in 'MaxInventoryAgeHours', 'MaxSignatureAgeHours') {
    if ($config[$key] -isnot [int] -or $config[$key] -le 0) {
        throw "$key must be a positive integer."
    }
}

$scope = Import-IndexedAuditCsv -Path $ScopeCsv -Header 'DeviceId'
if ($scope.Count -eq 0) { throw 'Empty scope. Check the AD export.' }
$inventory = Import-IndexedAuditCsv -Path $InventoryCsv -Header 'DeviceId,CollectedAtUtc,Mode,RealtimeEnabled,SignaturesUpdatedUtc'

foreach ($id in ($scope.Keys | Sort-Object)) {
    $row = $inventory[$id]
    $inventoryStatus = 'Missing'
    $protectionStatus = 'NotAssessed'
    $signatureStatus = 'NotAssessed'
    $collected = $null
    $updated = $null

    if ($null -ne $row) {
        $collected = ConvertFrom-AuditTimestamp -Value $row.CollectedAtUtc
        if ($null -eq $collected -or $collected -gt $AsOf) {
            $inventoryStatus = 'InvalidTime'
        }
        elseif (($AsOf - $collected).TotalHours -gt $config.MaxInventoryAgeHours) {
            $inventoryStatus = 'Stale'
        }
        else {
            $inventoryStatus = 'Current'
            if ([string]::IsNullOrWhiteSpace($row.Mode)) {
                $protectionStatus = 'UnknownMode'
            }
            elseif ($row.Mode -ne 'Normal') {
                $protectionStatus = 'ReviewMode'
            }
            else {
                $protectionStatus = switch ($row.RealtimeEnabled) {
                    'true' { 'RealtimeEnabled' }
                    'false' { 'RealtimeDisabled' }
                    default { 'UnknownRealtime' }
                }
                $updated = ConvertFrom-AuditTimestamp -Value $row.SignaturesUpdatedUtc
                $signatureStatus = if ($null -eq $updated -or $updated -gt $collected) { 'Unknown' }
                elseif (($collected - $updated).TotalHours -gt $config.MaxSignatureAgeHours) { 'Stale' }
                else { 'Current' }
            }
        }
    }

    [pscustomobject][ordered]@{
        DeviceId             = $id
        InventoryStatus      = $inventoryStatus
        ProtectionStatus     = $protectionStatus
        SignatureStatus      = $signatureStatus
        CollectedAtUtc       = $collected
        SignaturesUpdatedUtc = $updated
    }
}
