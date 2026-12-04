# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Bee
#Requires -Version 7.0
<#
.SYNOPSIS
    Run PSScriptAnalyzer on scanner scripts; warnings and errors fail the run.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$scannerDir = Join-Path -Path $repoRoot -ChildPath 'scanner'

# Same version CI pins in ci/config.toml, so local runs match CI. Change both together.
$analyzerVersion = '1.25.0'

if (-not (Get-Module -ListAvailable -Name PSScriptAnalyzer | Where-Object { $_.Version -eq $analyzerVersion })) {
    Install-Module -Name PSScriptAnalyzer -RequiredVersion $analyzerVersion -Force -Scope CurrentUser -SkipPublisherCheck
}

Import-Module -Name PSScriptAnalyzer -RequiredVersion $analyzerVersion

$scripts = Get-ChildItem -Path $scannerDir -Filter '*.ps1' -Recurse -File
if (-not $scripts) {
    Write-Error "No PowerShell scripts found under $scannerDir"
}

$allIssues = @()
foreach ($script in $scripts) {
    Write-Output ("Analyzing {0}" -f $script.FullName)
    $issues = Invoke-ScriptAnalyzer -Path $script.FullName -Severity @('Error', 'Warning')
    if ($issues) {
        $allIssues += $issues
        $issues | ForEach-Object {
            Write-Output ("{0}: {1} {2} :: {3}" -f $_.Severity, $_.ScriptName, $_.Line, $_.Message)
        }
    }
}

if ($allIssues.Count -gt 0) {
    Write-Error ("PSScriptAnalyzer failed with {0} issue(s) (warnings count as failures)." -f $allIssues.Count)
}

Write-Output 'PSScriptAnalyzer passed with zero warnings/errors.'
