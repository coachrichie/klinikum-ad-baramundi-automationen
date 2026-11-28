[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory, Position = 0)][string] $ScopeCsv,
    [Parameter(Mandatory, Position = 1)][string] $InventoryCsv,
    [Parameter(Mandatory, Position = 2)][string] $ConfigPath,
    [DateTimeOffset] $AsOf = [DateTimeOffset]::UtcNow
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Import-AuditRows {
    param([string] $Path, [string] $Header)

    $firstLine = Get-Content -LiteralPath $Path -TotalCount 1 -Encoding UTF8
    $quotedHeader = '"' + ($Header -replace ',', '","') + '"'
    if ($firstLine -ne $Header -and $firstLine -ne $quotedHeader) {
        throw "Unexpected CSV header. Expected: $Header"
    }
    Import-Csv -LiteralPath $Path -Encoding UTF8
}

function New-AuditIndex {
    param([AllowEmptyCollection()][object[]] $Rows)

    $index = @{}
    foreach ($row in $Rows) {
        $id = ([string] $row.DeviceId).Trim()
        if ($id -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]{0,252}$') {
            throw 'Invalid DeviceId. Use normalized DNS names.'
        }
        if ($index.ContainsKey($id)) {
            throw 'Duplicate DeviceId in CSV.'
        }
        $index[$id] = $row
    }
    return $index
}

$settings = Import-PowerShellDataFile -LiteralPath $ConfigPath
if (-not $settings.ContainsKey('MaxAgeHours') -or $settings.MaxAgeHours -isnot [int] -or
    $settings.MaxAgeHours -lt 1 -or $settings.MaxAgeHours -gt 8760) {
    throw 'MaxAgeHours must be an integer between 1 and 8760.'
}

$scope = New-AuditIndex -Rows @(Import-AuditRows -Path $ScopeCsv -Header 'DeviceId')
if ($scope.Count -eq 0) {
    throw 'Scope is empty. Check the AD export.'
}
$inventory = New-AuditIndex -Rows @(Import-AuditRows -Path $InventoryCsv -Header 'DeviceId,CollectedAtUtc,DomainEnabled,PrivateEnabled,PublicEnabled')
$culture = [Globalization.CultureInfo]::InvariantCulture

foreach ($id in ($scope.Keys | Sort-Object)) {
    $row = $inventory[$id]
    $collected = [DateTimeOffset]::MinValue
    $timeText = if ($null -ne $row) { [string] $row.CollectedAtUtc } else { '' }
    $validTime = [DateTimeOffset]::TryParseExact(
        $timeText, "yyyy-MM-ddTHH:mm:ss'Z'", $culture,
        [Globalization.DateTimeStyles]::AssumeUniversal, [ref] $collected
    )
    foreach ($profile in 'Domain', 'Private', 'Public') {
        $status = if ($null -eq $row) { 'Missing' }
        elseif (-not $validTime -or $collected -gt $AsOf) { 'InvalidTime' }
        elseif (($AsOf - $collected).TotalHours -gt $settings.MaxAgeHours) { 'Stale' }
        else {
            switch ([string] $row.("${profile}Enabled")) {
                'true' { 'Enabled' }
                'false' { 'Disabled' }
                default { 'Unknown' }
            }
        }
        [pscustomobject][ordered]@{
            DeviceId       = $id
            Profile        = $profile
            Status         = $status
            CollectedAtUtc = if ($validTime) { $collected.UtcDateTime.ToString('o', $culture) }
        }
    }
}
