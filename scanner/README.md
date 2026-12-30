# Scanner (v0 starter)

Windows-side inventory collector. **This is a v0 starter**, not a finished product.

## Requirements

- PowerShell 7 (preferred) or Windows PowerShell 5.1
- Run locally on the Windows machine you want to inventory

## Usage

```powershell
# PowerShell 7
pwsh -File .\Collect-Inventory.ps1 -OutputPath .\examples\my-inventory.json

# Windows PowerShell 5.1
powershell -File .\Collect-Inventory.ps1 -OutputPath .\examples\my-inventory.json
```

Add `-Redact` before you share the file. It removes the computer name, user name, MAC addresses, connection names, and disk serial numbers. The list of installed apps stays, so read it once before you post it.

Omitting `-OutputPath` writes `inventory-<timestamp>.json` in the current directory.

## What it collects (v0)

- CPU (name, cores, logical processors)
- GPU(s) via CIM/WMI
- Network adapters
- Disk drives
- Installed applications (registry uninstall keys on Windows)

## Limits

- Does not score Linux compatibility yet (that is the engine’s job).
- Does not upload anything.
- App inventory is best-effort and may miss Store-only apps.
- Modules under `modules/` are reserved for future collectors; v0 is a single script.

## Lint

CI runs PSScriptAnalyzer with severities Error and Warning treated as failures.
