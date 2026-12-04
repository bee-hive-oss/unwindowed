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

Omitting `-OutputPath` writes `inventory-<timestamp>.json` in the current directory.

## Privacy

The scanner never collects personal or identifying information, under any setting. There is no
option to turn it on, because it is never needed to judge Linux compatibility.

Never collected: computer name, host name, user name, domain or workgroup, SIDs, email addresses,
MAC or IP addresses, disk, BIOS, board or system serial numbers and UUIDs, product keys and install
IDs, network connection names, app install dates and install paths, and any file path (paths can
contain your user name).

Each CIM query names only the properties it needs, so nothing else is read. The output format is
fixed by [`schema/inventory.schema.json`](schema/inventory.schema.json), which rejects unknown
fields. `python scripts/check-scanner-privacy.py` fails if an identifier field or source comes back.
App names, versions and publishers that look like a folder path, a share, a link or an address
with an at sign are left out, because a per-user installer can put your account folder into them.
Review the JSON before you share it anyway: an app you installed for your user only may carry a
name you chose. The scanner prints only the output file name, not its full path.

## What it collects (v0)

- System: manufacturer, model, system type, total RAM, firmware (BIOS) maker and version
- OS: edition, version, build number, architecture, PowerShell version
- CPU: name, maker, cores, logical processors, max clock
- GPU(s): name, video memory, driver version, video processor
- Network adapters (physical only): name, maker, adapter type
- Disk drives: model, interface, media type, size
- Installed applications (registry uninstall keys on Windows): name, version, publisher

The output carries `schemaVersion` 2; version 1 had host identifier fields and is retired.

## Limits

- Does not score Linux compatibility yet (that is the engine’s job).
- Does not upload anything.
- App inventory is best-effort and may miss Store-only apps.
- Modules under `modules/` are reserved for future collectors; v0 is a single script.

## Lint

CI runs PSScriptAnalyzer with severities Error and Warning treated as failures.
