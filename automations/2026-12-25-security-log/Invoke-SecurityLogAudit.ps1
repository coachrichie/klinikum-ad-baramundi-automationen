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

$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
foreach ($key in 'MinimumSizeMiB', 'MaxInventoryAgeHours') {
    if ($config[$key] -isnot [int] -or $config[$key] -le 0) {
        throw "$key must be a positive integer."
    }
}
$minimumBytes = [long] $config.MinimumSizeMiB * 1MB
$scope = Import-IndexedAuditCsv -Path $ScopeCsv -Header 'DeviceId'
if ($scope.Count -eq 0) { throw 'Empty scope. Check the AD export.' }
$inventory = Import-IndexedAuditCsv -Path $InventoryCsv -Header 'DeviceId,CollectedAtUtc,MaximumSizeBytes'
$culture = [Globalization.CultureInfo]::InvariantCulture

foreach ($id in ($scope.Keys | Sort-Object)) {
    $row = $inventory[$id]
    $sampleTime = $null
    $capacity = $null
    $status = 'Missing'

    if ($null -ne $row) {
        $time = [DateTimeOffset]::MinValue
        $validTime = [DateTimeOffset]::TryParseExact(
            [string] $row.CollectedAtUtc, "yyyy-MM-ddTHH:mm:ss'Z'", $culture,
            [Globalization.DateTimeStyles]::AssumeUniversal, [ref] $time
        )
        if ($validTime) { $sampleTime = $time.ToUniversalTime().ToString('o', $culture) }
        if (-not $validTime -or $time -gt $AsOf) {
            $status = 'InvalidTime'
        }
        elseif (($AsOf - $time).TotalHours -gt $config.MaxInventoryAgeHours) {
            $status = 'Stale'
        }
        else {
            $size = 0L
            $validSize = [long]::TryParse([string] $row.MaximumSizeBytes,
                [Globalization.NumberStyles]::None, $culture, [ref] $size)
            if (-not $validSize -or $size -le 0) { $status = 'UnknownCapacity' }
            else {
                $capacity = $size
                $status = if ($size -lt $minimumBytes) { 'BelowTarget' }
                else { 'MeetsCapacityTarget' }
            }
        }
    }

    [pscustomobject][ordered]@{
        DeviceId         = $id
        Status           = $status
        CollectedAtUtc   = $sampleTime
        MaximumSizeBytes = $capacity
        MinimumSizeBytes = $minimumBytes
    }
}
