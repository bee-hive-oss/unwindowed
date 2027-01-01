# Architecture notes

## Pipeline

```
Windows PC --scanner--> inventory.json --engine--> score + gaps --reports--> HTML
                              ^                      ^
                              |                      |
                       knowledge-base/          solutions/
```

1. **scanner/** runs on Windows, writes JSON only.
2. **knowledge-base/** holds verified YAML (schema-enforced). Empty means unknown, not broken.
3. **engine/** (not implemented) will match inventory to the knowledge base.
4. **reports/** renders the result; `template.html` holds the design with EXAMPLE rows until the engine fills it.
5. **solutions/** ships installable fixes with explicit risks.

## Honesty rules

- No invented compatibility facts.
- Example or demo data must be labeled (`example: true` or clear EXAMPLE markers).
- CI validates YAML against the schema, lints YAML/issue forms, and runs PSScriptAnalyzer on the scanner. Warnings fail the build.

## Platform notes

- Scanner paths are Windows-oriented by necessity.
- Solution docs target Linux installs and should not depend on a specific user’s home directory.
- The reference laptop entry is Lenovo Legion 5 15AHP10 (83M0) running Ubuntu 26.04.1.
