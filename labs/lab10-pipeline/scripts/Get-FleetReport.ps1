#Requires -Version 7.0
$ErrorActionPreference = 'Stop'

$LabRoot       = Split-Path -Parent $PSScriptRoot
$StaffPath     = Join-Path $LabRoot 'input\staff.csv'
$InventoryPath = Join-Path $LabRoot 'input\inventory.csv'
$OutputDir     = Join-Path $LabRoot 'output'
$CleanCsvPath  = Join-Path $OutputDir 'fleet-clean.csv'
$HtmlPath      = Join-Path $OutputDir 'fleet-report.html'

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# Step 1: Collect live machine data
$os = Get-CimInstance -ClassName Win32_OperatingSystem
$cs = Get-CimInstance -ClassName Win32_ComputerSystem
$disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
$uptime = Get-Uptime

$liveMachine = [PSCustomObject]@{
    Hostname   = $env:COMPUTERNAME.ToUpper()
    OS         = "$($os.Caption) $($os.Version)"
    MemoryGB   = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    FreeDiskGB = [math]::Round($disk.FreeSpace / 1GB, 1)
    UptimeDays = [math]::Round($uptime.TotalDays, 1)
    LastUser   = $cs.UserName
    ReportedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm')
}

# Build inventory lookup table (inventory.csv + live machine)
$inventoryRows = Import-Csv -Path $InventoryPath
$allMachines = @($inventoryRows) + @($liveMachine)
$machineByHost = @{}
foreach ($m in $allMachines) {
    $key = $m.Hostname.Trim().ToUpper()
    if ($key) { $machineByHost[$key] = $m }
}

# Department lookup table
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

# Step 2 & 3: Import, normalize, deduplicate, and validate staff.csv
$rawStaff = Import-Csv -Path $StaffPath
$rowsIn = $rawStaff.Count
$seenIds = [System.Collections.Generic.HashSet[string]]::new()
$duplicatesRemoved = 0
$assignedHosts = [System.Collections.Generic.HashSet[string]]::new()
$culture = [System.Globalization.CultureInfo]::InvariantCulture
$cleanRows = [System.Collections.Generic.List[object]]::new()

foreach ($row in $rawStaff) {
    $empId    = if ($null -ne $row.EmployeeId) { $row.EmployeeId.Trim() } else { '' }
    $fullName = if ($null -ne $row.FullName)   { $row.FullName.Trim() }   else { '' }
    $deptRaw  = if ($null -ne $row.Department) { $row.Department.Trim() } else { '' }
    $email    = if ($null -ne $row.Email)      { $row.Email.Trim().ToLower() } else { '' }
    $hostname = if ($null -ne $row.Hostname)   { $row.Hostname.Trim().ToUpper() } else { '' }
    $hireRaw  = if ($null -ne $row.HireDate)   { $row.HireDate.Trim() }   else { '' }

    if ($empId -ne '') {
        $idKey = $empId.ToUpper()
        if (-not $seenIds.Add($idKey)) {
            $duplicatesRemoved++
            continue
        }
    }

    $issues = [System.Collections.Generic.List[string]]::new()

    if ($empId -eq '')    { $issues.Add('missing EmployeeId') }
    if ($fullName -eq '') { $issues.Add('missing FullName') }

    $dept = $deptRaw
    if ($deptRaw -eq '') {
        $issues.Add('missing Department')
        $dept = 'Unassigned'
    } elseif ($deptMap.ContainsKey($deptRaw.ToLower())) {
        $dept = $deptMap[$deptRaw.ToLower()]
    } else {
        $issues.Add("unknown Department: $deptRaw")
    }

    $parsedDate = [datetime]::MinValue
    $hireDate = $hireRaw
    if ($hireRaw -eq '') {
        $issues.Add('missing HireDate')
    } elseif ([datetime]::TryParseExact($hireRaw, 'yyyy-MM-dd', $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsedDate)) {
        $hireDate = $parsedDate.ToString('yyyy-MM-dd')
    } elseif ([datetime]::TryParseExact($hireRaw, 'dd.MM.yyyy', $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsedDate)) {
        $hireDate = $parsedDate.ToString('yyyy-MM-dd')
    } else {
        $issues.Add("invalid/ambiguous HireDate: $hireRaw")
    }

    $osVal = ''; $memVal = ''; $diskVal = ''; $upVal = ''
    if ($hostname -eq '') {
        $issues.Add('missing Hostname')
    } elseif ($machineByHost.ContainsKey($hostname)) {
        $m = $machineByHost[$hostname]
        [void]$assignedHosts.Add($hostname)
        $osVal   = $m.OS
        $memVal  = $m.MemoryGB
        $diskVal = $m.FreeDiskGB
        $upVal   = $m.UptimeDays
    } else {
        $issues.Add('no machine report')
    }

    $status = if ($issues.Count -gt 0) { 'FLAGGED' } else { 'OK' }
    $issueText = $issues -join '; '

    $cleanRows.Add([PSCustomObject]@{
        EmployeeId = $empId
        FullName   = $fullName
        Department = $dept
        Email      = $email
        Hostname   = $hostname
        HireDate   = $hireDate
        OS         = $osVal
        MemoryGB   = $memVal
        FreeDiskGB = $diskVal
        UptimeDays = $upVal
        Status     = $status
        Issue      = $issueText
    })
}

$flaggedRows = @($cleanRows | Where-Object Status -eq 'FLAGGED')
$okRows      = @($cleanRows | Where-Object Status -eq 'OK')

$orphanMachines = @($allMachines | Where-Object {
    -not $assignedHosts.Contains($_.Hostname.Trim().ToUpper())
} | Select-Object Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays, LastUser)

$needsAttention = @($allMachines | Where-Object {
    ([double]$_.FreeDiskGB -lt 10) -or ([double]$_.UptimeDays -gt 30)
} | Select-Object Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays, LastUser)

# Step 5: Export clean CSV and HTML report
$cleanRows |
    Sort-Object Department, FullName |
    Export-Csv -Path $CleanCsvPath -NoTypeInformation -Encoding utf8BOM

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

$attentionHtml = $needsAttention | ConvertTo-Html -Fragment
$orphanHtml    = $orphanMachines | ConvertTo-Html -Fragment
$flaggedHtml   = $flaggedRows    | ConvertTo-Html -Fragment

$html = @"
<!DOCTYPE html>
<html lang='en'>
<head>
  <meta charset='utf-8' />
  <title>Fleet Report</title>
  $style
</head>
<body>
  <h1>Fleet Report</h1>
  <p>Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm') | Live Host: $($liveMachine.Hostname)</p>
  $summaryHtml
  $($deptSections -join "`n")
  <h2>Needs Attention (FreeDiskGB &lt; 10 or UptimeDays &gt; 30) — $($needsAttention.Count)</h2>
  $attentionHtml
  <h2>Machines With No Owner — $($orphanMachines.Count)</h2>
  $orphanHtml
  <h2>Flagged Rows — $($flaggedRows.Count)</h2>
  $flaggedHtml
</body>
</html>
"@

$html | Set-Content -Path $HtmlPath -Encoding UTF8

Write-Host "=== Fleet Report Summary ==="
Write-Host "Rows in:            $rowsIn"
Write-Host "Duplicates removed: $duplicatesRemoved"
Write-Host "Rows flagged:       $($flaggedRows.Count)"
Write-Host "Rows OK:            $($okRows.Count)"
Write-Host "Check:              $($okRows.Count) + $($flaggedRows.Count) + $duplicatesRemoved = $($okRows.Count + $flaggedRows.Count + $duplicatesRemoved)"
Write-Host "Saved: $CleanCsvPath"
Write-Host "Saved: $HtmlPath"