# unwindowed

Bridge the gap between a Windows PC and a Linux desktop you can actually live on.

unwindowed helps people move from Windows to Linux. A scanner lists the hardware and apps on a
Windows PC, and the project checks that list against a knowledge base of tested Linux
compatibility notes and fixes.

**Version:** 0.1.0, not released yet. The first public release will be tagged `v0.1.0` and listed
in [CHANGELOG.md](CHANGELOG.md).

**Status:** early stage. Contributors welcome. License: GPL-3.0-or-later.

## What works today

- **Windows scanner** (`scanner/Collect-Inventory.ps1`): writes a JSON list of your CPU, GPUs,
  network adapters, disks, OS version and installed apps. It runs only on your computer and sends
  nothing anywhere. It never collects personal or identifying information (no computer or account
  name, no network addresses, no serial numbers), under any setting. See
  [scanner/README.md](scanner/README.md).
- **Knowledge base** (`knowledge-base/`): YAML notes checked against a JSON Schema. One laptop is
  verified so far (Lenovo Legion 5 15AHP10). Empty lists mean "not verified yet", not "broken".
- **One tested fix**: a fan curve for the Lenovo Legion 5 15AHP10 under Linux
  (`solutions/hardware/lenovo-legion-fans/`).

Example scanner output: [scanner/examples/sample-output.json](scanner/examples/sample-output.json)
(clearly marked example data, not from a real machine).

## Planned

- A matching engine that turns scanner JSON into a compatibility report with reasons, using
  `reports/template.html` (today a static template; the engine does not exist yet).
- More verified hardware and software entries and more fixes.
- Optional sharing of a report so gaps become issues people can work on. Sharing will always be
  off unless you choose it, and you will see the exact JSON first. The design is in
  [docs/telemetry.md](docs/telemetry.md).

## Layout

| Path | Purpose |
|------|---------|
| `scanner/` | PowerShell inventory collector (v0 starter) |
| `knowledge-base/` | Hardware/software YAML + JSON Schema |
| `engine/` | Scoring engine (language undecided) |
| `reports/` | HTML report template |
| `solutions/` | Installable / documented fixes |
| `docs/` | Architecture notes |
| `.github/` | Issue forms, PR template, CI |

## Run the scanner

1. Read `docs/architecture.md`.
2. On Windows, run the scanner (PowerShell 7 preferred; 5.1 supported) and keep the JSON output:

   ```powershell
   pwsh -File .\scanner\Collect-Inventory.ps1 -OutputPath .\my-inventory.json
   ```

   Review the JSON before you share it with anyone.
3. Browse `knowledge-base/` for matching hardware/software notes; empty lists mean “not verified yet”.
4. Try a solution under `solutions/` only after reading its README (risks included).

The scoring engine and polished reports are not ready yet; do not treat empty knowledge-base lists as “unsupported”.

## Contribution guide

See [CONTRIBUTING.md](CONTRIBUTING.md). Short version:

- Never invent compatibility facts. Use `example: true` or leave lists empty.
- Real data only, with sources and dates.
- Silent warnings are errors; CI must stay green on your exact commit.
- License: GPL-3.0-or-later. By contributing you agree your changes are under GPL-3.0-or-later.

## License

Copyright (C) 2026 Bee.

unwindowed is free software under the [GNU General Public License, version 3 or (at your option) any later version](LICENSE) (SPDX: `GPL-3.0-or-later`). Source files carry an `SPDX-License-Identifier` line.
