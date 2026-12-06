[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $ScopeCsv,
    [Parameter(Mandatory)][string] $InventoryCsv,
    [Parameter(Mandatory)][string] $ConfigPath,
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

$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
foreach ($key in 'MaxAgeHours', 'MaxAbsOffsetMs') {
    if ($config[$key] -isnot [int] -or $config[$key] -le 0) {
        throw "$key must be a positive integer."
    }
}
$scope = Import-IndexedAuditCsv -Path $ScopeCsv -Header 'DeviceId'
if ($scope.Count -eq 0) { throw 'Empty scope. Check the AD export.' }
$inventory = Import-IndexedAuditCsv -Path $InventoryCsv -Header 'DeviceId,CollectedAtUtc,OffsetMs'
$culture = [Globalization.CultureInfo]::InvariantCulture

foreach ($id in ($scope.Keys | Sort-Object)) {
    $row = $inventory[$id]
    $observedAt = $null
    $offsetMs = $null
    $status = 'Missing'

    if ($null -ne $row) {
        $time = [DateTimeOffset]::MinValue
        $validTime = [DateTimeOffset]::TryParseExact(
            [string] $row.CollectedAtUtc, "yyyy-MM-ddTHH:mm:ss'Z'", $culture,
            [Globalization.DateTimeStyles]::AssumeUniversal, [ref] $time
        )
        if ($validTime) { $observedAt = $time.ToUniversalTime().ToString('o', $culture) }
        if (-not $validTime -or $time -gt $AsOf) {
            $status = 'InvalidTime'
        }
        elseif (($AsOf - $time).TotalHours -gt $config.MaxAgeHours) {
            $status = 'Stale'
        }
        else {
            $value = 0L
            if ([long]::TryParse([string] $row.OffsetMs, [Globalization.NumberStyles]::Integer, $culture, [ref] $value)) {
                $offsetMs = $value
                $status = 'WithinLimit'
                if ($value -gt $config.MaxAbsOffsetMs -or $value -lt (-$config.MaxAbsOffsetMs)) {
                    $status = 'OutOfRange'
                }
            }
            else {
                $status = 'UnknownOffset'
            }
        }
    }

    [pscustomobject][ordered]@{
        DeviceId       = $id
        Status         = $status
        OffsetMs       = $offsetMs
        CollectedAtUtc = $observedAt
        LimitMs        = $config.MaxAbsOffsetMs
    }
}
