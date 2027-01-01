# Knowledge-base schema

`entry.schema.json` is the JSON Schema (Draft 2020-12) for every YAML file under `knowledge-base/hardware/` and `knowledge-base/software/`.

## Document shape

```yaml
kind: cpu          # cpu | gpu | wifi | laptop | software
version: 1
description: optional human summary
entries: []        # list of entry objects
```

## Entry rules

- `id` is lowercase kebab-case.
- Real entries **must** include `verified` (`"YYYY-MM-DD"` with quotes, or YAML turns it into a date) and at least one `sources` string.
- Placeholder or demo rows set `example: true` and must not be treated as compatibility proof.
- Empty `entries: []` means “nothing verified yet”, not “everything fails”.

Validate locally with `scripts/validate-knowledge-base.py` (also run by CI).
