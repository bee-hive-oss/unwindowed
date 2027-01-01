#Requires -Version 5.1
<#
.SYNOPSIS
    v0 starter: collect CPU, GPU, network, disk, and installed-app inventory as JSON.

.DESCRIPTION
    Targets PowerShell 7 and remains usable on Windows PowerShell 5.1.
    This is a starter script, not a finished product. It does not score Linux
    compatibility and does not upload data.

.PARAMETER OutputPath
    Optional path for the JSON file. Defaults to inventory-<timestamp>.json
    in the current directory.

.EXAMPLE
    pwsh -File .\Collect-Inventory.ps1 -OutputPath .\my-inventory.json
#>
[CmdletBinding()]
param(
    [Parameter()]
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-CpuInventory {
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    [pscustomobject]@{
        Name                      = [string]$cpu.Name
        Manufacturer              = [string]$cpu.Manufacturer
        NumberOfCores             = [int]$cpu.NumberOfCores
        NumberOfLogicalProcessors = [int]$cpu.NumberOfLogicalProcessors
        MaxClockSpeedMHz          = [int]$cpu.MaxClockSpeed
    }
}

function Get-GpuMemoryByte {
    # AdapterRAM is a uint32 and tops out at 4 GB. The display driver keeps the
    # real size as a 64-bit registry value. Returns null when it is missing.
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$PnpDeviceId
    )

    $control = 'HKLM:\SYSTEM\CurrentControlSet'
    $device = Get-ItemProperty -LiteralPath "$control\Enum\$PnpDeviceId" -ErrorAction SilentlyContinue
    if (-not $device -or -not $device.PSObject.Properties['Driver']) {
        return $null
    }
    $driver = Get-ItemProperty -LiteralPath "$control\Control\Class\$($device.Driver)" -ErrorAction SilentlyContinue
    if (-not $driver -or -not $driver.PSObject.Properties['HardwareInformation.qwMemorySize']) {
        return $null
    }
    $driver.'HardwareInformation.qwMemorySize' -as [uint64]
}

function Get-GpuInventory {
    Get-CimInstance -ClassName Win32_VideoController | ForEach-Object {
        [pscustomobject]@{
            Name            = [string]$_.Name
            AdapterRAM      = $_.AdapterRAM
            MemorySizeBytes = Get-GpuMemoryByte -PnpDeviceId ([string]$_.PNPDeviceID)
            DriverVersion   = [string]$_.DriverVersion
            VideoProcessor  = [string]$_.VideoProcessor
        }
    }
}

function Get-NetworkInventory {
    Get-CimInstance -ClassName Win32_NetworkAdapter |
        Where-Object { $_.PhysicalAdapter -eq $true } |
        ForEach-Object {
            [pscustomobject]@{
                Name            = [string]$_.Name
                Manufacturer    = [string]$_.Manufacturer
                MacAddress      = [string]$_.MACAddress
                AdapterType     = [string]$_.AdapterType
                NetConnectionID = [string]$_.NetConnectionID
            }
        }
}

function Get-DiskInventory {
    Get-CimInstance -ClassName Win32_DiskDrive | ForEach-Object {
        [pscustomobject]@{
            Model         = [string]$_.Model
            InterfaceType = [string]$_.InterfaceType
            MediaType     = [string]$_.MediaType
            SizeBytes     = $_.Size
            SerialNumber  = [string]$_.SerialNumber
        }
    }
}

function Get-InstalledAppsInventory {
    $paths = @(
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )

    $apps = foreach ($path in $paths) {
        if (-not (Test-Path -Path $path)) {
            continue
        }
        Get-ItemProperty -Path $path -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName } |
            ForEach-Object {
                [pscustomobject]@{
                    Name        = [string]$_.DisplayName
                    Version     = [string]$_.DisplayVersion
                    Publisher   = [string]$_.Publisher
                    InstallDate = [string]$_.InstallDate
                }
            }
    }

    $apps |
        Sort-Object -Property Name -Unique
}

function Get-InventoryDocument {
    $timestamp = (Get-Date).ToUniversalTime().ToString('o')
    [pscustomobject]@{
        schemaVersion  = 1
        collector      = 'unwindowed/scanner/Collect-Inventory.ps1'
        collectorNote  = 'v0 starter - example structure; not a compatibility verdict'
        collectedAtUtc = $timestamp
        host = [pscustomobject]@{
            ComputerName = [string]$env:COMPUTERNAME
            UserName     = [string]$env:USERNAME
            OS           = [string][System.Environment]::OSVersion.VersionString
            PowerShell   = [string]$PSVersionTable.PSVersion
        }
        cpu             = Get-CpuInventory
        gpus            = @(Get-GpuInventory)
        networkAdapters = @(Get-NetworkInventory)
        disks           = @(Get-DiskInventory)
        installedApps   = @(Get-InstalledAppsInventory)
    }
}

if (-not $OutputPath) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $OutputPath = Join-Path -Path (Get-Location) -ChildPath ("inventory-{0}.json" -f $stamp)
}

$document = Get-InventoryDocument
$json = $document | ConvertTo-Json -Depth 6
$fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
$dir = Split-Path -Parent $fullPath
if ($dir -and -not (Test-Path -Path $dir)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}
Set-Content -Path $fullPath -Value $json -Encoding utf8
Write-Output ("Wrote inventory to {0}" -f $fullPath)
