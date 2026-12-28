# unwindowed

Bridge the gap between a Windows PC and a Linux desktop you can actually live on.

unwindowed is a public Bee Hive OSS project ([beehive-oss.pages.dev](https://beehive-oss.pages.dev)).

**Status:** public and early (v0.1.0, not a finished release). The inventory scanner and knowledge base are in the tree, but the scoring engine and polished reports are not ready yet. Empty knowledge-base lists mean "not verified yet," not "unsupported."

License: [GNU General Public License v3.0](LICENSE) (GPL-3.0).

## Goals

1. **Inventory what you have** — a Windows-side scanner that records CPU, GPU, network, disks, and installed apps as JSON.
2. **Match against a knowledge base** — hardware and software compatibility notes, scored honestly (no invented facts).
3. **Point to real fixes** — community-proven solutions for the gaps that still hurt (hybrid NVIDIA, laptop fans, LibreOffice gaps, and more).
4. **Stay current** — CI fails on schema drift, lint warnings, and silent issues. Current stable tooling only.

## Layout

| Path | Purpose |
|------|---------|
| `scanner/` | PowerShell inventory collector (v0 starter) |
| `knowledge-base/` | Hardware/software YAML + JSON Schema |
| `engine/` | Scoring engine (language undecided) |
| `reports/` | HTML report template |
| `solutions/` | Installable / documented fixes |
| `docs/` | Architecture notes |
| `.github/` | Not in this repository (no issue forms or PR template here) |

## How to use (today)

1. Read `docs/architecture.md`.
2. On Windows, run `scanner/Collect-Inventory.ps1` (PowerShell 7 preferred; 5.1 supported) and keep the JSON output.
3. Browse `knowledge-base/` for matching hardware/software notes — empty lists mean “not verified yet”.
4. Try a solution under `solutions/` only after reading its README (risks included).

The scoring engine and polished reports are not ready yet; do not treat empty knowledge-base lists as “unsupported”.


## Contribution guide

See [CONTRIBUTING.md](CONTRIBUTING.md). Short version:

- Never invent compatibility facts. Use `example: true` or leave lists empty.
- Real data only, with sources and dates.
- Silent warnings are errors — CI must stay green on your exact commit.
- License: GPL-3.0. By contributing you agree your changes are under GPL-3.0.

## License

[GNU General Public License v3.0](LICENSE).
