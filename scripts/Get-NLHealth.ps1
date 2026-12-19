<#
.SYNOPSIS
    Daily health check for the Northern Lights domain controller.
.DESCRIPTION
    Checks services, disk space, replication, backups, locked-out accounts
    and DHCP scope usage, then saves a report to C:\Reports.
    Run on NL-DC01 as an administrator.
#>

$ReportFolder = "C:\Reports"
$Today        = Get-Date -Format "yyyy-MM-dd"
$ReportFile   = "$ReportFolder\health-$Today.txt"

# Every check adds one row to this list: Check, Status (OK/WARN/FAIL), Detail
$results = @()

function Add-Result {
    param($Check, $Status, $Detail)
    $script:results += [PSCustomObject]@{
        Check  = $Check
        Status = $Status
        Detail = $Detail
    }
}

# 1. Services ---------------------------------------------------------------
$services = "NTDS", "DNS", "DHCPServer", "Netlogon", "W32Time"
foreach ($name in $services) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if ($svc -and $svc.Status -eq "Running") {
        Add-Result "Service $name" "OK" "Running"
    } else {
        Add-Result "Service $name" "FAIL" "Not running"
    }
}

# 2. Disk space (warn below 20% free) ---------------------------------------
foreach ($letter in "C", "E") {
    $vol = Get-Volume -DriveLetter $letter -ErrorAction SilentlyContinue
    if (-not $vol) {
        Add-Result "Disk $letter" "FAIL" "Drive not found"
        continue
    }
    $freeGB  = [math]::Round($vol.SizeRemaining / 1GB, 1)
    $pctFree = [math]::Round($vol.SizeRemaining / $vol.Size * 100)
    if ($pctFree -lt 20) { $status = "WARN" } else { $status = "OK" }
    Add-Result "Disk $letter" $status "$freeGB GB free ($pctFree%)"
}

# 3. Replication and second DC ------------------------------------------------
$partners = Get-ADReplicationPartnerMetadata -Target $env:COMPUTERNAME -ErrorAction SilentlyContinue
if (-not $partners) {
    Add-Result "Replication" "FAIL" "No replication partners found"
}
foreach ($p in $partners) {
    if ($p.LastReplicationResult -eq 0) {
        Add-Result "Replication" "OK" "Last success $($p.LastReplicationSuccess)"
    } else {
        Add-Result "Replication" "FAIL" "Error code $($p.LastReplicationResult)"
    }
}

if (Test-Connection -ComputerName "NL-DC02" -Count 1 -Quiet) {
    Add-Result "Ping NL-DC02" "OK" "Reachable"
} else {
    Add-Result "Ping NL-DC02" "FAIL" "No reply"
}

# 4. Backup (warn if older than 24 hours) ------------------------------------
$wb = Get-WBSummary -ErrorAction SilentlyContinue
if (-not $wb -or -not $wb.LastSuccessfulBackupTime) {
    Add-Result "Backup" "FAIL" "No successful backup found"
} else {
    $hoursOld = [math]::Round(((Get-Date) - $wb.LastSuccessfulBackupTime).TotalHours)
    if ($wb.LastBackupResultHR -ne 0) {
        Add-Result "Backup" "FAIL" "Last backup failed (code $($wb.LastBackupResultHR))"
    } elseif ($hoursOld -gt 24) {
        Add-Result "Backup" "WARN" "Last success $hoursOld hours ago"
    } else {
        Add-Result "Backup" "OK" "Last success $($wb.LastSuccessfulBackupTime)"
    }
}

# 5. Locked-out accounts -----------------------------------------------------
$locked = @(Search-ADAccount -LockedOut)
if ($locked.Count -gt 0) {
    Add-Result "Locked accounts" "WARN" ($locked.SamAccountName -join ", ")
} else {
    Add-Result "Locked accounts" "OK" "None"
}

# 6. DHCP scope usage (warn at 80% or more) -----------------------------------
foreach ($s in Get-DhcpServerv4ScopeStatistics) {
    $pct = [math]::Round($s.PercentageInUse)
    if ($pct -ge 80) { $status = "WARN" } else { $status = "OK" }
    Add-Result "DHCP $($s.ScopeId)" $status "$($s.InUse) in use, $($s.Free) free ($pct%)"
}

# Save the report ------------------------------------------------------------
if (-not (Test-Path $ReportFolder)) {
    New-Item -Path $ReportFolder -ItemType Directory | Out-Null
}

$problems = @($results | Where-Object Status -ne "OK").Count

$header = @"
Northern Lights health report
Server:         $env:COMPUTERNAME
Date:           $(Get-Date -Format "yyyy-MM-dd HH:mm")
Problems found: $problems

"@

$header | Out-File $ReportFile
$results | Format-Table -AutoSize | Out-String -Width 200 | Out-File $ReportFile -Append

# Also show it on screen
$header
$results | Format-Table -AutoSize
Write-Host "Report saved to $ReportFile"
