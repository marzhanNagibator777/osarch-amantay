<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.

.DESCRIPTION
    Imports a raw HR CSV file, trims whitespace, normalises email casing,
    department names, and unambiguous dates (yyyy-MM-dd and dd.MM.yyyy),
    removes duplicate records by normalised email (falling back to EmployeeId
    when available), flags unrepairable rows instead of dropping them silently,
    and exports both a clean CSV and a grouped HTML report.

.PARAMETER InputPath
    Path to the source HR CSV file.

.PARAMETER OutputDir
    Directory where staff-clean.csv and staff-report.html will be written.

.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output

.EXAMPLE
    Get-Help .\Build-StaffReport.ps1 -Full
#>
#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string]$InputPath,

    [Parameter(Mandatory)]
    [string]$OutputDir
)

$ErrorActionPreference = 'Stop'

# Graceful handling of missing input file (clear message, non-zero exit code)
if (-not (Test-Path -Path $InputPath -PathType Leaf)) {
    [Console]::Error.WriteLine("ERROR: Input file not found: $InputPath")
    exit 1
}

if (-not (Test-Path -Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$CleanCsvPath = Join-Path -Path $OutputDir -ChildPath 'staff-clean.csv'
$HtmlPath     = Join-Path -Path $OutputDir -ChildPath 'staff-report.html'

$deptMap = @{
    'it'                     = 'IT'
    'i.t.'                   = 'IT'
    'information technology' = 'IT'
    'finance'                = 'Finance'
    'fin'                    = 'Finance'
    'hr'                     = 'HR'
    'human resources'        = 'HR'
    'sales'                  = 'Sales'
    'logistics'              = 'Logistics'
}

$rawRows = @(Import-Csv -Path $InputPath)
$rowsIn = $rawRows.Count
$seenKeys = [System.Collections.Generic.HashSet[string]]::new()
$duplicatesRemoved = 0
$culture = [System.Globalization.CultureInfo]::InvariantCulture
$cleanRows = [System.Collections.Generic.List[object]]::new()

foreach ($row in $rawRows) {
    $empId    = if ($row.PSObject.Properties['EmployeeId'] -and $null -ne $row.EmployeeId) { $row.EmployeeId.Trim() } else { '' }
    $fullName = if ($row.PSObject.Properties['FullName']   -and $null -ne $row.FullName)   { $row.FullName.Trim() }   else { '' }
    $deptRaw  = if ($row.PSObject.Properties['Department'] -and $null -ne $row.Department) { $row.Department.Trim() } else { '' }
    $email    = if ($row.PSObject.Properties['Email']      -and $null -ne $row.Email)      { $row.Email.Trim().ToLower() } else { '' }
    $hireRaw  = if ($row.PSObject.Properties['HireDate']   -and $null -ne $row.HireDate)   { $row.HireDate.Trim() }   else { '' }

    # Deduplicate by normalised Email (or EmployeeId if Email is empty)
    $dedupKey = if ($email -ne '') { "EMAIL:$email" } elseif ($empId -ne '') { "ID:$($empId.ToUpper())" } else { '' }
    if ($dedupKey -ne '' -and -not $seenKeys.Add($dedupKey)) {
        $duplicatesRemoved++
        continue
    }

    $issues = [System.Collections.Generic.List[string]]::new()

    if ($fullName -eq '') { $issues.Add('missing FullName') }
    if ($email -eq '')    { $issues.Add('missing Email') }

    $dept = $deptRaw
    if ($deptRaw -eq '') {
        $issues.Add('missing Department')
        $dept = 'Unassigned'
    } elseif ($deptMap.ContainsKey($deptRaw.ToLower())) {
        $dept = $deptMap[$deptRaw.ToLower()]
    } else {
        $issues.Add("unknown Department: $deptRaw")
    }

    $hireDate = $hireRaw
    $parsedDate = [datetime]::MinValue
    if ($row.PSObject.Properties['HireDate']) {
        if ($hireRaw -eq '') {
            $issues.Add('missing HireDate')
        } elseif ([datetime]::TryParseExact($hireRaw, 'yyyy-MM-dd', $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsedDate)) {
            $hireDate = $parsedDate.ToString('yyyy-MM-dd')
        } elseif ([datetime]::TryParseExact($hireRaw, 'dd.MM.yyyy', $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsedDate)) {
            $hireDate = $parsedDate.ToString('yyyy-MM-dd')
        } else {
            $issues.Add("invalid/ambiguous HireDate: $hireRaw")
        }
    }

    $status = if ($issues.Count -gt 0) { 'FLAGGED' } else { 'OK' }

    $cleanRows.Add([PSCustomObject]@{
        EmployeeId = $empId
        FullName   = $fullName
        Department = $dept
        Email      = $email
        HireDate   = $hireDate
        Status     = $status
        Issue      = ($issues -join '; ')
    })
}

$flaggedRows = @($cleanRows | Where-Object Status -eq 'FLAGGED')
$okRows      = @($cleanRows | Where-Object Status -eq 'OK')

# Export clean CSV (UTF-8 with BOM for Excel compatibility)
$cleanRows |
    Sort-Object Department, FullName |
    Export-Csv -Path $CleanCsvPath -NoTypeInformation -Encoding utf8BOM

# Build grouped HTML report
$style = @'
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 24px; color: #222; }
  h1 { color: #1a3a5c; border-bottom: 2px solid #1a3a5c; padding-bottom: 6px; }
  h2 { color: #2c5282; margin-top: 28px; }
  table { border-collapse: collapse; width: 100%; margin-top: 8px; font-size: 13px; }
  th, td { border: 1px solid #cbd5e0; padding: 6px 10px; text-align: left; }
  th { background: #edf2f7; }
  tr:nth-child(even) { background: #f7fafc; }
  .summary { display: flex; gap: 16px; margin: 16px 0; }
  .card { background: #edf2f7; border-left: 4px solid #2c5282; padding: 10px 16px; border-radius: 4px; }
</style>
'@

$summaryHtml = @"
<div class='summary'>
  <div class='card'><strong>Rows In:</strong> $rowsIn</div>
  <div class='card'><strong>Duplicates Removed:</strong> $duplicatesRemoved</div>
  <div class='card'><strong>Rows Flagged:</strong> $($flaggedRows.Count)</div>
  <div class='card'><strong>Rows OK:</strong> $($okRows.Count)</div>
</div>
<p>Check: $rowsIn = $($okRows.Count) + $($flaggedRows.Count) + $duplicatesRemoved</p>
"@

$deptSections = $cleanRows | Group-Object Department | Sort-Object Name | ForEach-Object {
    $frag = $_.Group | Sort-Object FullName | ConvertTo-Html -Fragment
    "<h2>Department: $($_.Name) ($($_.Count))</h2>`n$frag"
}

$flaggedHtml = $flaggedRows | ConvertTo-Html -Fragment

$html = @"
<!DOCTYPE html>
<html lang='en'>
<head>
  <meta charset='utf-8' />
  <title>HR Staff Report</title>
  $style
</head>
<body>
  <h1>HR Staff Report</h1>
  <p>Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm') | Source: $(Split-Path -Leaf $InputPath)</p>
  $summaryHtml
  $($deptSections -join "`n")
  <h2>Flagged Rows — $($flaggedRows.Count)</h2>
  $flaggedHtml
</body>
</html>
"@

$html | Set-Content -Path $HtmlPath -Encoding UTF8

Write-Host "=== HR Staff Report Summary ==="
Write-Host "Rows in:            $rowsIn"
Write-Host "Duplicates removed: $duplicatesRemoved"
Write-Host "Rows flagged:       $($flaggedRows.Count)"
Write-Host "Rows OK:            $($okRows.Count)"
Write-Host "Check:              $($okRows.Count) + $($flaggedRows.Count) + $duplicatesRemoved = $($okRows.Count + $flaggedRows.Count + $duplicatesRemoved)"
Write-Host "Saved: $CleanCsvPath"
Write-Host "Saved: $HtmlPath"