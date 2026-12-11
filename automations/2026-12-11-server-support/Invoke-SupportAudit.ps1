[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][string] $ScopeCsv,
    [Parameter(Mandatory, Position = 1)][string] $InventoryCsv,
    [Parameter(Mandatory, Position = 2)][string] $ConfigPath,
    [string] $AsOf = [datetime]::UtcNow.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$culture = [Globalization.CultureInfo]::InvariantCulture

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

$date = [datetime]::ParseExact($AsOf, 'yyyy-MM-dd', $culture)
$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
foreach ($key in 'WarnWithinDays', 'MaxInventoryAgeDays') {
    if ($config[$key] -isnot [int] -or $config[$key] -lt 0) {
        throw "$key must be a nonnegative integer."
    }
}
if ($config['ExtendedSupportEnd'] -isnot [hashtable] -or $config.ExtendedSupportEnd.Count -eq 0) {
    throw 'ExtendedSupportEnd must contain product keys and ISO dates.'
}
$endDates = @{}
foreach ($key in $config.ExtendedSupportEnd.Keys) {
    if ($key -isnot [string] -or $key -notmatch '^[a-z0-9][a-z0-9-]*$') { throw 'Invalid catalog product key.' }
    $endDates[$key] = [datetime]::ParseExact([string] $config.ExtendedSupportEnd[$key], 'yyyy-MM-dd', $culture)
}

$scope = Import-IndexedAuditCsv -Path $ScopeCsv -Header 'DeviceId'
if ($scope.Count -eq 0) { throw 'Empty scope. Check the AD export.' }
$inventory = Import-IndexedAuditCsv -Path $InventoryCsv -Header 'DeviceId,CollectedOn,ProductKey'

foreach ($id in ($scope.Keys | Sort-Object)) {
    $row = $inventory[$id]
    $status = 'Missing'
    $product = $null
    $collected = $null
    $end = $null
    $days = $null

    if ($null -ne $row) {
        $observed = [datetime]::MinValue
        $product = ([string] $row.ProductKey).Trim()
        $validDate = [datetime]::TryParseExact([string] $row.CollectedOn, 'yyyy-MM-dd',
            $culture, [Globalization.DateTimeStyles]::None, [ref] $observed)
        if ($validDate) { $collected = $observed.ToString('yyyy-MM-dd', $culture) }
        if (-not $validDate -or $observed -gt $date) { $status = 'InvalidDate' }
        elseif (($date - $observed).Days -gt $config.MaxInventoryAgeDays) { $status = 'Stale' }
        elseif (-not $endDates.ContainsKey($product)) {
            $product = $null
            $status = 'UnknownProduct'
        }
        else {
            $end = $endDates[$product].ToString('yyyy-MM-dd', $culture)
            $days = ($endDates[$product] - $date).Days
            $status = if ($days -lt 0) { 'ExtendedSupportEnded' }
            elseif ($days -eq 0) { 'SupportEndsToday' }
            elseif ($days -le $config.WarnWithinDays) { 'SupportEnding' }
            else { 'OutsideWarningWindow' }
        }
    }

    [pscustomobject][ordered]@{
        DeviceId           = $id
        ProductKey         = if ($end) { $product }
        Status             = $status
        CollectedOn        = $collected
        ExtendedSupportEnd = $end
        DaysUntilEnd       = $days
        AsOf               = $AsOf
    }
}
