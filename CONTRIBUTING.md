# Contributing to unwindowed

Thanks for helping. This project only ships **verified** compatibility data and fixes.

## Rules

1. **No invented facts.** If you have not tested it, leave the list empty or mark the entry `example: true` with clearly fake placeholder values.
2. **Source every claim.** Include `sources` (URLs or “tested on &lt;machine&gt; on &lt;date&gt;”) and `verified: YYYY-MM-DD` when you add real data.
3. **Match the schema.** Every knowledge-base YAML file must validate against `knowledge-base/schema/entry.schema.json`. CI rejects invalid files.
4. **Fail loud.** Do not silence linters, skip CI jobs, or hide warnings. Fix them.
5. **Current versions only.** Prefer the latest stable GitHub Actions majors and dependency releases.
6. **License.** Contributions are accepted under GPL-3.0.

## Pull requests

- Use the PR template.
- One concern per PR when practical.
- CI on your exact head SHA must be green before merge.

## Issue reports

Use the issue forms:

- Hardware report
- Software gap
- Bug report

