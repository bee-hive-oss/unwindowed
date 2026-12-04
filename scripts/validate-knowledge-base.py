#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Bee
"""Validate every knowledge-base YAML file against entry.schema.json.

Exits non-zero on the first error. Warnings are not used; failures are errors.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import yaml
from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[1]
SCHEMA_PATH = ROOT / "knowledge-base" / "schema" / "entry.schema.json"
KB_ROOT = ROOT / "knowledge-base"


def iter_yaml_files() -> list[Path]:
    files: list[Path] = []
    for sub in ("hardware", "software"):
        base = KB_ROOT / sub
        files.extend(sorted(base.rglob("*.yml")))
        files.extend(sorted(base.rglob("*.yaml")))
    return files


def main() -> int:
    schema = json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))
    validator = Draft202012Validator(schema)
    files = iter_yaml_files()
    if not files:
        print("ERROR: no knowledge-base YAML files found", file=sys.stderr)
        return 1

    errors = 0
    for path in files:
        rel = path.relative_to(ROOT)
        try:
            data = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            print(f"ERROR: {rel}: YAML parse failed: {exc}", file=sys.stderr)
            errors += 1
            continue
        if data is None:
            print(f"ERROR: {rel}: empty document", file=sys.stderr)
            errors += 1
            continue
        file_errors = sorted(validator.iter_errors(data), key=lambda e: list(e.path))
        if file_errors:
            for err in file_errors:
                where = "/".join(str(p) for p in err.path) or "(root)"
                print(f"ERROR: {rel}: {where}: {err.message}", file=sys.stderr)
            errors += len(file_errors)
        else:
            print(f"OK: {rel}")

    if errors:
        print(f"FAILED: {errors} schema error(s)", file=sys.stderr)
        return 1
    print(f"PASSED: {len(files)} file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
