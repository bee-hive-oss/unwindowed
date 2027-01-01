# Contributing to unwindowed

Thanks for helping. This project only ships **verified** compatibility data and fixes.

## Rules

1. **No invented facts.** If you have not tested it, leave the list empty or mark the entry `example: true` with clearly fake placeholder values.
2. **Source every claim.** Include `sources` (URLs or “tested on &lt;machine&gt; on &lt;date&gt;”) and `verified: "YYYY-MM-DD"` (with the quotes, or YAML turns it into a date) when you add real data.
3. **Match the schema.** Every knowledge-base YAML file must validate against `knowledge-base/schema/entry.schema.json`. CI rejects invalid files.
4. **Fail loud.** Do not silence linters, skip CI jobs, or hide warnings. Fix them.
5. **Current versions only.** Prefer the latest stable GitHub Actions majors and dependency releases.
6. **License.** Contributions are accepted under GPL-3.0.

## Pull requests

- Describe the change and why it is correct in the PR description. This repository has no PR template.
- One concern per PR when practical.
- CI on your exact head SHA must be green before merge.

## Issue reports

This repository has no issue forms. Open a plain issue and say which kind of report it is:

- Hardware report: the machine, the component, and what you observed
- Software gap: the Windows app, the Linux alternative you tried, and what is missing
- Bug report: what you did, what you expected, and what happened

