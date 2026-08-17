# PC Info - extended Windows hardware and system information.
# Uses built-in Windows PowerShell cmdlets and CIM/WMI classes only.

[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
$ErrorActionPreference = 'SilentlyContinue'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$FastfetchConfig = Join-Path $ProjectRoot 'config.jsonc'

function Get-CimSafe {
    param(
        [Parameter(Mandatory = $true)][string]$ClassName,
        [string]$Namespace = 'root/cimv2'
    )

    try {
        @(Get-CimInstance -ClassName $ClassName -Namespace $Namespace -ErrorAction Stop)
    }
    catch {
        @()
    }
}

function Format-Value {
    param($Value, [string]$Fallback = 'Unavailable')
    if ($null -eq $Value -or [string]::IsNullOrWhiteSpace([string]$Value)) { return $Fallback }
    return [string]$Value
}

function Format-Bytes {
    param($Bytes)
    if ($null -eq $Bytes -or [double]$Bytes -le 0) { return 'Unavailable' }
    $units = @('B', 'KB', 'MB', 'GB', 'TB', 'PB')
    $index = 0
    [double]$value = $Bytes
    while ($value -ge 1024 -and $index -lt ($units.Count - 1)) {
        $value /= 1024
        $index++
    }
    return ('{0:N2} {1}' -f $value, $units[$index])
}

function Format-Date {
    param($DateValue)
    if ($null -eq $DateValue) { return 'Unavailable' }
    try { return ([datetime]$DateValue).ToString('yyyy-MM-dd HH:mm:ss') }
    catch { return [string]$DateValue }
}

function Get-ArchitectureName {
    param($Code)
    switch ([int]$Code) {
        0 { 'x86' }
        5 { 'ARM' }
        6 { 'Itanium' }
        9 { 'x64' }
        12 { 'ARM64' }
        default { "Code $Code" }
    }
}

function Get-BatteryStatusName {
    param($Code)
    switch ([int]$Code) {
        1 { 'Discharging' }
        2 { 'AC connected, not charging' }
        3 { 'Fully charged' }
        4 { 'Low' }
        5 { 'Critical' }
        6 { 'Charging' }
        7 { 'Charging and high' }
        8 { 'Charging and low' }
        9 { 'Charging and critical' }
        10 { 'Undefined' }
        11 { 'Partially charged' }
        default { 'Unavailable' }
    }
}

function Convert-UInt16String {
    param($Values)
    if ($null -eq $Values) { return 'Unavailable' }
    $characters = foreach ($value in $Values) {
        if ([int]$value -ne 0) { [char][int]$value }
    }
    $text = -join $characters
    if ([string]::IsNullOrWhiteSpace($text)) { return 'Unavailable' }
    return $text.Trim()
}

function Write-Section {
    param([Parameter(Mandatory = $true)][string]$Title)
    Clear-Host
    Write-Host ''
    Write-Host "=== $Title ===" -ForegroundColor Cyan
    Write-Host ''
}

function Write-Item {
    param([string]$Name, $Value)
    Write-Host ('  {0,-24} {1}' -f $Name, (Format-Value $Value))
}

function Wait-ForReturn {
    Write-Host ''
    [void](Read-Host 'Press Enter to return to the menu')
}

function Show-Home {
    Clear-Host
    Write-Host ''
    Write-Host '  PC INFO' -ForegroundColor Cyan
    Write-Host '  Fastfetch overview + built-in Windows diagnostics' -ForegroundColor DarkGray
    Write-Host ''

    if (Get-Command fastfetch -ErrorAction SilentlyContinue) {
        & fastfetch --config $FastfetchConfig
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'Fastfetch could not load the configuration.' -ForegroundColor Yellow
        }
    }
    else {
        Write-Host 'Fastfetch is not available in PATH.' -ForegroundColor Yellow
    }

    Write-Host ''
    Write-Host '[1] System summary       [2] CPU              [3] GPU'
    Write-Host '[4] RAM                  [5] Storage          [6] Network'
    Write-Host '[7] Windows / BIOS       [8] Battery          [9] Monitors'
    Write-Host '[0] Exit'
    Write-Host ''
}

function Show-SystemSummary {
    Write-Section 'System summary'
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    $computer = Get-CimSafe 'Win32_ComputerSystem' | Select-Object -First 1
    $cpu = Get-CimSafe 'Win32_Processor' | Select-Object -First 1
    $lastBoot = if ($os) { [datetime]$os.LastBootUpTime } else { $null }
    $uptime = if ($lastBoot) { (Get-Date) - $lastBoot } else { $null }

    Write-Item 'Computer name' $env:COMPUTERNAME
    Write-Item 'Manufacturer' $computer.Manufacturer
    Write-Item 'Model' $computer.Model
    Write-Item 'Operating system' $os.Caption
    Write-Item 'OS build' "$($os.Version) (build $($os.BuildNumber))"
    Write-Item 'Architecture' $os.OSArchitecture
    Write-Item 'CPU' $cpu.Name
    Write-Item 'Installed RAM' (Format-Bytes $computer.TotalPhysicalMemory)
    Write-Item 'Last boot' (Format-Date $lastBoot)
    if ($uptime) { Write-Item 'Uptime' ('{0} days, {1:hh\:mm\:ss}' -f [math]::Floor($uptime.TotalDays), $uptime) }
    Wait-ForReturn
}

function Show-CPU {
    Write-Section 'CPU'
    $processors = Get-CimSafe 'Win32_Processor'
    if (-not $processors) {
        Write-Host 'CPU information is unavailable.' -ForegroundColor Yellow
    }
    foreach ($cpu in $processors) {
        Write-Host ("  {0}" -f (Format-Value $cpu.Name)) -ForegroundColor White
        Write-Item 'Manufacturer' $cpu.Manufacturer
        Write-Item 'Architecture' (Get-ArchitectureName $cpu.Architecture)
        Write-Item 'Cores' $cpu.NumberOfCores
        Write-Item 'Logical processors' $cpu.NumberOfLogicalProcessors
        Write-Item 'Current clock' (if ($cpu.CurrentClockSpeed) { "$($cpu.CurrentClockSpeed) MHz" } else { 'Unavailable' })
        Write-Item 'Maximum clock' (if ($cpu.MaxClockSpeed) { "$($cpu.MaxClockSpeed) MHz" } else { 'Unavailable' })
        Write-Item 'Current load' (if ($null -ne $cpu.LoadPercentage) { "$($cpu.LoadPercentage)%" } else { 'Unavailable' })
        Write-Item 'L2 cache' (if ($cpu.L2CacheSize) { "$($cpu.L2CacheSize) KB" } else { 'Unavailable' })
        Write-Item 'L3 cache' (if ($cpu.L3CacheSize) { "$($cpu.L3CacheSize) KB" } else { 'Unavailable' })
        Write-Host ''
    }
    Wait-ForReturn
}

function Show-GPU {
    Write-Section 'GPU'
    $gpus = Get-CimSafe 'Win32_VideoController'
    if (-not $gpus) {
        Write-Host 'GPU information is unavailable.' -ForegroundColor Yellow
    }
    foreach ($gpu in $gpus) {
        Write-Host ("  {0}" -f (Format-Value $gpu.Name)) -ForegroundColor White
        Write-Item 'Video processor' $gpu.VideoProcessor
        Write-Item 'Dedicated VRAM' (Format-Bytes $gpu.AdapterRAM)
        Write-Item 'Driver version' $gpu.DriverVersion
        Write-Item 'Driver date' (Format-Date $gpu.DriverDate)
        Write-Item 'Current resolution' (if ($gpu.CurrentHorizontalResolution) { "$($gpu.CurrentHorizontalResolution)x$($gpu.CurrentVerticalResolution)" } else { 'Unavailable' })
        Write-Item 'Refresh rate' (if ($gpu.CurrentRefreshRate) { "$($gpu.CurrentRefreshRate) Hz" } else { 'Unavailable' })
        Write-Item 'Video mode' $gpu.VideoModeDescription
        Write-Host ''
    }
    Write-Host 'Note: temperature, live GPU load and clocks require vendor-specific tools.' -ForegroundColor DarkGray
    Wait-ForReturn
}

function Show-RAM {
    Write-Section 'Memory (RAM)'
    $computer = Get-CimSafe 'Win32_ComputerSystem' | Select-Object -First 1
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    $total = [double]$computer.TotalPhysicalMemory
    $free = if ($os) { [double]$os.FreePhysicalMemory * 1KB } else { 0 }
    $used = [math]::Max(0, $total - $free)
    $percent = if ($total -gt 0) { [math]::Round(($used / $total) * 100, 1) } else { 0 }

    Write-Item 'Installed' (Format-Bytes $total)
    Write-Item 'In use (approx.)' (Format-Bytes $used)
    Write-Item 'Available' (Format-Bytes $free)
    Write-Item 'Usage' "$percent%"
    Write-Host ''
    Write-Host '  Memory modules' -ForegroundColor White
    $modules = Get-CimSafe 'Win32_PhysicalMemory'
    if (-not $modules) { Write-Host '  Unavailable' }
    foreach ($module in $modules) {
        $speed = if ($module.ConfiguredClockSpeed) { $module.ConfiguredClockSpeed } else { $module.Speed }
        Write-Host ("  Slot: {0}" -f (Format-Value $module.DeviceLocator)) -ForegroundColor Gray
        Write-Item '    Capacity' (Format-Bytes $module.Capacity)
        Write-Item '    Speed' (if ($speed) { "$speed MHz" } else { 'Unavailable' })
        Write-Item '    Manufacturer' $module.Manufacturer
        Write-Item '    Part number' $module.PartNumber
    }
    Wait-ForReturn
}

function Show-Storage {
    Write-Section 'Storage'
    $physicalDisks = @()
    if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
        $physicalDisks = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Sort-Object DeviceId)
    }

    if ($physicalDisks) {
        Write-Host '  Physical drives' -ForegroundColor White
        foreach ($disk in $physicalDisks) {
            Write-Host ("  {0}" -f (Format-Value $disk.FriendlyName)) -ForegroundColor Gray
            Write-Item '    Type' $disk.MediaType
            Write-Item '    Bus' $disk.BusType
            Write-Item '    Size' (Format-Bytes $disk.Size)
            Write-Item '    Health' $disk.HealthStatus
            Write-Item '    Operational state' $disk.OperationalStatus
            Write-Item '    Serial number' $disk.SerialNumber
        }
    }
    else {
        Write-Host 'Physical-disk health details are unavailable on this Windows version.' -ForegroundColor Yellow
    }

    Write-Host ''
    Write-Host '  Volumes' -ForegroundColor White
    $volumes = Get-CimSafe 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 }
    foreach ($volume in $volumes) {
        $usedPercent = if ($volume.Size -gt 0) { [math]::Round((1 - ($volume.FreeSpace / $volume.Size)) * 100, 1) } else { 0 }
        Write-Host ("  {0} {1}" -f $volume.DeviceID, (Format-Value $volume.VolumeName 'Local Disk')) -ForegroundColor Gray
        Write-Item '    File system' $volume.FileSystem
        Write-Item '    Total' (Format-Bytes $volume.Size)
        Write-Item '    Free' (Format-Bytes $volume.FreeSpace)
        Write-Item '    Used' "$usedPercent%"
    }
    Wait-ForReturn
}

function Show-Network {
    Write-Section 'Network'
    $adapters = @()
    if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
        $adapters = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -ne 'Disabled' })
    }

    if ($adapters) {
        foreach ($adapter in $adapters) {
            Write-Host ("  {0}" -f (Format-Value $adapter.Name)) -ForegroundColor White
            Write-Item 'Status' $adapter.Status
            Write-Item 'Link speed' $adapter.LinkSpeed
            Write-Item 'MAC address' $adapter.MacAddress
            $ipv4 = Get-NetIPAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
                Where-Object { $_.IPAddress -notlike '169.254*' } | Select-Object -First 1
            $gateway = Get-NetRoute -InterfaceIndex $adapter.ifIndex -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
                Sort-Object RouteMetric | Select-Object -First 1
            $dns = Get-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
            Write-Item 'IPv4 address' $ipv4.IPAddress
            Write-Item 'Prefix length' $ipv4.PrefixLength
            Write-Item 'Default gateway' $gateway.NextHop
            Write-Item 'DNS servers' (($dns.ServerAddresses) -join ', ')
            Write-Host ''
        }
    }
    else {
        $configs = Get-CimSafe 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled }
        if (-not $configs) { Write-Host 'Active network adapters are unavailable.' -ForegroundColor Yellow }
        foreach ($config in $configs) {
            Write-Host ("  {0}" -f (Format-Value $config.Description)) -ForegroundColor White
            Write-Item 'MAC address' $config.MACAddress
            Write-Item 'IPv4 address' (($config.IPAddress | Where-Object { $_ -match '^\d+\.' }) -join ', ')
            Write-Item 'Default gateway' ($config.DefaultIPGateway -join ', ')
            Write-Item 'DNS servers' ($config.DNSServerSearchOrder -join ', ')
            Write-Host ''
        }
    }
    Wait-ForReturn
}

function Show-WindowsFirmware {
    Write-Section 'Windows / BIOS / motherboard'
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    $bios = Get-CimSafe 'Win32_BIOS' | Select-Object -First 1
    $board = Get-CimSafe 'Win32_BaseBoard' | Select-Object -First 1
    $computer = Get-CimSafe 'Win32_ComputerSystem' | Select-Object -First 1

    Write-Host '  Windows' -ForegroundColor White
    Write-Item 'Edition' $os.Caption
    Write-Item 'Version / build' "$($os.Version) / $($os.BuildNumber)"
    Write-Item 'Architecture' $os.OSArchitecture
    Write-Item 'Install date' (Format-Date $os.InstallDate)
    Write-Item 'Last boot' (Format-Date $os.LastBootUpTime)
    Write-Item 'System directory' $os.SystemDirectory
    Write-Host ''
    Write-Host '  Firmware' -ForegroundColor White
    Write-Item 'BIOS vendor' $bios.Manufacturer
    Write-Item 'BIOS name' $bios.Name
    Write-Item 'BIOS version' $bios.SMBIOSBIOSVersion
    Write-Item 'BIOS release date' (Format-Date $bios.ReleaseDate)
    Write-Item 'BIOS mode' (if (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State') { 'UEFI (Secure Boot state present)' } else { 'Legacy or unavailable' })
    Write-Host ''
    Write-Host '  Motherboard' -ForegroundColor White
    Write-Item 'Manufacturer' $board.Manufacturer
    Write-Item 'Product' $board.Product
    Write-Item 'Version' $board.Version
    Write-Item 'Serial number' $board.SerialNumber
    Write-Item 'System model' "$($computer.Manufacturer) $($computer.Model)"
    Wait-ForReturn
}

function Show-Battery {
    Write-Section 'Battery'
    $batteries = Get-CimSafe 'Win32_Battery'
    $staticData = Get-CimSafe 'BatteryStaticData' 'root\wmi' | Select-Object -First 1
    $fullCapacity = Get-CimSafe 'BatteryFullChargedCapacity' 'root\wmi' | Select-Object -First 1

    if (-not $batteries) {
        Write-Host 'No Windows battery was detected. This is normal on desktop PCs.' -ForegroundColor Yellow
        Wait-ForReturn
        return
    }

    foreach ($battery in $batteries) {
        Write-Item 'Name' $battery.Name
        Write-Item 'Status' (Get-BatteryStatusName $battery.BatteryStatus)
        Write-Item 'Charge remaining' (if ($null -ne $battery.EstimatedChargeRemaining) { "$($battery.EstimatedChargeRemaining)%" } else { 'Unavailable' })
        Write-Item 'Estimated runtime' (if ($battery.EstimatedRunTime -and $battery.EstimatedRunTime -ne 71582788) { "$($battery.EstimatedRunTime) minutes" } else { 'Unavailable' })
        Write-Item 'Chemistry' $battery.Chemistry
        Write-Item 'Voltage' (if ($battery.DesignVoltage) { "$($battery.DesignVoltage) mV" } else { 'Unavailable' })
    }

    $designCapacity = if ($staticData) { [double]$staticData.DesignedCapacity } else { 0 }
    $currentFullCapacity = if ($fullCapacity) { [double]$fullCapacity.FullChargedCapacity } else { 0 }
    if ($designCapacity -gt 0 -and $currentFullCapacity -gt 0) {
        $wear = [math]::Round((1 - ($currentFullCapacity / $designCapacity)) * 100, 1)
        Write-Host ''
        Write-Item 'Design capacity' "$designCapacity mWh"
        Write-Item 'Full charge capacity' "$currentFullCapacity mWh"
        Write-Item 'Estimated wear' "$wear%"
    }
    else {
        Write-Host ''
        Write-Host 'Capacity and wear are not exposed by this battery driver.' -ForegroundColor DarkGray
    }
    Wait-ForReturn
}

function Show-Monitors {
    Write-Section 'Monitors'
    $monitorIds = Get-CimSafe 'WmiMonitorID' 'root\wmi' | Where-Object { $_.Active }
    $desktopMonitors = Get-CimSafe 'Win32_DesktopMonitor'
    $gpus = Get-CimSafe 'Win32_VideoController'

    if ($monitorIds) {
        foreach ($monitor in $monitorIds) {
            $name = Convert-UInt16String $monitor.UserFriendlyName
            $manufacturer = Convert-UInt16String $monitor.ManufacturerName
            $serial = Convert-UInt16String $monitor.SerialNumberID
            Write-Host ("  {0}" -f $name) -ForegroundColor White
            Write-Item 'Manufacturer code' $manufacturer
            Write-Item 'Serial number' $serial
            Write-Item 'Instance' $monitor.InstanceName
            Write-Host ''
        }
    }
    elseif ($desktopMonitors) {
        foreach ($monitor in $desktopMonitors) {
            Write-Host ("  {0}" -f (Format-Value $monitor.Name $monitor.MonitorType)) -ForegroundColor White
            Write-Item 'Reported resolution' (if ($monitor.ScreenWidth) { "$($monitor.ScreenWidth)x$($monitor.ScreenHeight)" } else { 'Unavailable' })
            Write-Host ''
        }
    }
    else {
        Write-Host 'Monitor information is unavailable.' -ForegroundColor Yellow
    }

    Write-Host '  Active display modes' -ForegroundColor White
    foreach ($gpu in $gpus) {
        if ($gpu.CurrentHorizontalResolution) {
            Write-Host ("  {0}: {1}x{2} @ {3} Hz" -f (Format-Value $gpu.Name), $gpu.CurrentHorizontalResolution, $gpu.CurrentVerticalResolution, $gpu.CurrentRefreshRate)
        }
    }
    Wait-ForReturn
}

do {
    Show-Home
    $choice = (Read-Host 'Choose an option').Trim()
    switch ($choice) {
        '1' { Show-SystemSummary }
        '2' { Show-CPU }
        '3' { Show-GPU }
        '4' { Show-RAM }
        '5' { Show-Storage }
        '6' { Show-Network }
        '7' { Show-WindowsFirmware }
        '8' { Show-Battery }
        '9' { Show-Monitors }
        '0' { break }
        'q' { break }
        'Q' { break }
        default {
            Write-Host 'Unknown option.' -ForegroundColor Yellow
            Start-Sleep -Seconds 1
        }
    }
} while ($true)
