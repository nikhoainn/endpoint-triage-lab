param(
    [switch]$Remediate,
    [switch]$DryRun
)

$ErrorActionPreference = "SilentlyContinue"
$Root = Split-Path -Parent $PSScriptRoot
$ConfigPath = "$Root\configs\thresholds.json"
if (-not (Test-Path $ConfigPath)) {
    throw "Missing config file at $ConfigPath"
}
$Config = Get-Content $ConfigPath | ConvertFrom-Json
$Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
$Checks = @()

# 1. Disk Space Check (C:)
$Disk = Get-PSDrive -Name C
$FreePct = [math]::Round(($Disk.Free / ($Disk.Used + $Disk.Free)) * 100, 1)
$Checks += [PSCustomObject]@{
    check  = "disk_space_c"
    status = if ($FreePct -ge $Config.disk_free_percent_min) { "PASS" } else { "FAIL" }
    value  = "$FreePct% free"
    target = ">= $($Config.disk_free_percent_min)% free"
    action = "None"
}

# 2. Memory Usage Check
$OS = Get-CimInstance Win32_OperatingSystem
$MemUsedPct = [math]::Round((($OS.TotalVisibleMemorySize - $OS.FreePhysicalMemory) / $OS.TotalVisibleMemorySize) * 100, 1)
$Checks += [PSCustomObject]@{
    check  = "memory_usage"
    status = if ($MemUsedPct -le $Config.memory_used_percent_max) { "PASS" } else { "WARN" }
    value  = "$MemUsedPct% used"
    target = "<= $($Config.memory_used_percent_max)% used"
    action = "None"
}

# 3. Critical Services Check (+ Safe Remediation)
foreach ($SvcName in $Config.critical_services) {
    $Svc = Get-Service -Name $SvcName
    $Action = "None"
    $Status = "PASS"

    if (-not $Svc) {
        $Status = "FAIL"
        $Value = "Service not found"
    } elseif ($Svc.Status -ne "Running") {
        $Status = "FAIL"
        $Value = "Status: $($Svc.Status)"
        if ($Remediate -and -not $DryRun) {
            Start-Service -Name $SvcName
            Start-Sleep -Seconds 2
            $SvcAfter = Get-Service -Name $SvcName
            if ($SvcAfter.Status -eq "Running") {
                $Status = "REMEDIATED"
                $Action = "Started $SvcName (verified Running)"
            } else {
                $Action = "Attempted start of $SvcName (still $($SvcAfter.Status))"
            }
        } elseif ($DryRun) {
            $Action = "[DRY-RUN] Would start service $SvcName"
        }
    } else {
        $Value = "Status: Running"
    }

    $Checks += [PSCustomObject]@{
        check  = "service_$SvcName"
        status = $Status
        value  = $Value
        target = "Running"
        action = $Action
    }
}

# 4. DNS Resolution Check
foreach ($HostName in $Config.dns_test_hosts) {
    $Dns = Resolve-DnsName -Name $HostName -ErrorAction SilentlyContinue
    $Checks += [PSCustomObject]@{
        check  = "dns_$HostName"
        status = if ($Dns) { "PASS" } else { "FAIL" }
        value  = if ($Dns) { ($Dns | Select-Object -First 1 -ExpandProperty IPAddress) } else { "Unresolved" }
        target = "Resolves to IP"
        action = "None"
    }
}

# Build & Save Report
$Report = [PSCustomObject]@{
    timestamp = $Timestamp
    hostname  = $env:COMPUTERNAME
    mode      = if ($DryRun) { "dry-run" } elseif ($Remediate) { "remediate" } else { "audit-only" }
    checks    = $Checks
}

$LogsDir = "$Root\logs"
if (-not (Test-Path $LogsDir)) {
    New-Item -ItemType Directory -Path $LogsDir | Out-Null
}
$OutPath = "$LogsDir\audit-report.json"
$Report | ConvertTo-Json -Depth 4 | Set-Content -Path $OutPath -Encoding UTF8

# Console Summary
$Checks | Format-Table check, status, value, action -AutoSize
Write-Host "Report saved to $OutPath" -ForegroundColor Cyan
