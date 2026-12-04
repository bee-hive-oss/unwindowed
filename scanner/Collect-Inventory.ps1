# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Bee
#Requires -Version 5.1
<#
.SYNOPSIS
    v0 starter: collect hardware, OS and installed-app inventory as JSON.

.DESCRIPTION
    Targets PowerShell 7 and remains usable on Windows PowerShell 5.1.
    This is a starter script, not a finished product. It does not score Linux
    compatibility and does not upload data.

    Privacy rule: the scanner never collects personal or identifying
    information, under any setting. It only reads the CIM properties listed
    in each query below (model names, versions, sizes, counts). See
    scanner/README.md and scripts/check-scanner-privacy.py.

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

# Every query names its properties, so nothing else is read from the machine.

function Get-SystemInventory {
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem -Property Manufacturer, Model, SystemType, TotalPhysicalMemory
    $fw = Get-CimInstance -ClassName Win32_BIOS -Property Manufacturer, SMBIOSBIOSVersion | Select-Object -First 1
    [pscustomobject]@{
        Manufacturer             = [string]$cs.Manufacturer
        Model                    = [string]$cs.Model
        SystemType               = [string]$cs.SystemType
        TotalPhysicalMemoryBytes = [uint64]$cs.TotalPhysicalMemory
        FirmwareManufacturer     = [string]$fw.Manufacturer
        FirmwareVersion          = [string]$fw.SMBIOSBIOSVersion
    }
}

function Get-OsInventory {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -Property Caption, Version, BuildNumber, OSArchitecture
    [pscustomobject]@{
        Caption      = [string]$os.Caption
        Version      = [string]$os.Version
        BuildNumber  = [string]$os.BuildNumber
        Architecture = [string]$os.OSArchitecture
        PowerShell   = [string]$PSVersionTable.PSVersion
    }
}

function Get-CpuInventory {
    $cpu = Get-CimInstance -ClassName Win32_Processor -Property Name, Manufacturer, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed |
        Select-Object -First 1
    [pscustomobject]@{
        Name                      = [string]$cpu.Name
        Manufacturer              = [string]$cpu.Manufacturer
        NumberOfCores             = [int]$cpu.NumberOfCores
        NumberOfLogicalProcessors = [int]$cpu.NumberOfLogicalProcessors
        MaxClockSpeedMHz          = [int]$cpu.MaxClockSpeed
    }
}

function Get-GpuInventory {
    Get-CimInstance -ClassName Win32_VideoController -Property Name, AdapterRAM, DriverVersion, VideoProcessor | ForEach-Object {
        [pscustomobject]@{
            Name           = [string]$_.Name
            AdapterRAM     = $_.AdapterRAM
            DriverVersion  = [string]$_.DriverVersion
            VideoProcessor = [string]$_.VideoProcessor
        }
    }
}

function Get-NetworkInventory {
    Get-CimInstance -ClassName Win32_NetworkAdapter -Property Name, Manufacturer, AdapterType, PhysicalAdapter |
        Where-Object { $_.PhysicalAdapter -eq $true } |
        ForEach-Object {
            [pscustomobject]@{
                Name         = [string]$_.Name
                Manufacturer = [string]$_.Manufacturer
                AdapterType  = [string]$_.AdapterType
            }
        }
}

function Get-DiskInventory {
    Get-CimInstance -ClassName Win32_DiskDrive -Property Model, InterfaceType, MediaType, Size | ForEach-Object {
        [pscustomobject]@{
            Model         = [string]$_.Model
            InterfaceType = [string]$_.InterfaceType
            MediaType     = [string]$_.MediaType
            SizeBytes     = $_.Size
        }
    }
}

function Get-SafeAppText {
    # App names come from installers, and a per-user installer can put a folder
    # path or an address with an at sign into them. Any value that looks like a
    # path, a share, a link or an address is replaced with an empty string, so
    # it is never written to the report. Nothing else on the machine is read.
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowNull()]
        [object]$Value
    )

    $text = ([string]$Value).Trim()
    if ($text -match '[\\/]' -or $text -match '^[A-Za-z]:' -or $text -match '@' -or $text -match '://') {
        return ''
    }
    return $text
}

function Get-InstalledAppsInventory {
    $paths = @(
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )

    $apps = foreach ($path in $paths) {
        # Only DisplayName, DisplayVersion and Publisher are kept; install paths and dates are dropped.
        if (-not (Test-Path -Path $path)) {
            continue
        }
        Get-ItemProperty -Path $path -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName } |
            ForEach-Object {
                [pscustomobject]@{
                    Name      = Get-SafeAppText -Value $_.DisplayName
                    Version   = Get-SafeAppText -Value $_.DisplayVersion
                    Publisher = Get-SafeAppText -Value $_.Publisher
                }
            } |
            Where-Object { $_.Name }
    }

    $apps |
        Sort-Object -Property Name -Unique
}

function Get-InventoryDocument {
    $timestamp = (Get-Date).ToUniversalTime().ToString('o')
    [pscustomobject]@{
        schemaVersion   = 2
        collector       = 'unwindowed/scanner/Collect-Inventory.ps1'
        collectorNote   = 'v0 starter: example structure; not a compatibility verdict'
        collectedAtUtc  = $timestamp
        system          = Get-SystemInventory
        os              = Get-OsInventory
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
# Print only the file name: the full path can hold the account folder name.
Write-Output ("Wrote inventory to {0}" -f (Split-Path -Leaf $fullPath))
