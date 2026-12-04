#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Bee
"""Static privacy guard for the Windows scanner.

Rule: the scanner never records personal or identifying information,
because it is never needed. This check fails if identifier fields or the
APIs that read them come back. It reads files only; it runs nothing.

Checks:
  1. scanner/**/*.ps1 does not use identifier sources (environment user and
     machine variables, MAC, serial, IP, domain, SID, product key, network
     configuration and user account classes, install paths and dates).
  2. Field names in the schema, the example output and the script's output
     objects are not identifier names.
  3. Every output field the script builds is declared in the schema, which
     rejects unknown fields, so a new field needs a reviewed schema change.
  4. The example output validates against the schema (needs jsonschema).

Usage: python scripts/check-scanner-privacy.py   (exit 0 = PASSED, 1 = FAILED)
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCANNER = ROOT / "scanner"
SCHEMA = SCANNER / "schema" / "inventory.schema.json"
SAMPLE = SCANNER / "examples" / "sample-output.json"

# Identifier sources in PowerShell. Word-boundary, case-insensitive.
BANNED_CODE = [
    r"COMPUTERNAME",
    r"USERNAME",
    r"USERDOMAIN\w*",
    r"USERPROFILE",
    r"HOMEPATH",
    r"HOMEDRIVE",
    r"LOCALAPPDATA",
    r"APPDATA",
    r"LOGONSERVER",
    r"MachineName",
    r"UserName",
    r"UserDomainName",
    r"MACAddress",
    r"PermanentAddress",
    r"SerialNumber",
    r"IdentifyingNumber",
    r"UUID",
    r"GUID",
    r"IPAddress",
    r"IPSubnet",
    r"DefaultIPGateway",
    r"DNSHostName",
    r"DNSDomain\w*",
    r"HostName",
    r"Domain",
    r"Workgroup",
    r"PrimaryOwnerName",
    r"RegisteredUser",
    r"Organization",
    r"SID",
    r"ProductKey",
    r"ProductID",
    r"OA3xOriginalProductKey",
    r"InstallDate",
    r"InstallLocation",
    r"InstallSource",
    r"UninstallString",
    r"NetConnectionID",
    r"PNPDeviceID",
    r"DeviceID",
    r"Win32_NetworkAdapterConfiguration",
    r"Win32_UserAccount",
    r"Win32_UserProfile",
    r"Win32_ComputerSystemProduct",
    r"Win32_BaseBoard",
    r"Win32_PhysicalMedia",
    r"SoftwareLicensingService",
    r"Get-NetIPAddress",
    r"Get-NetIPConfiguration",
    r"Get-NetAdapter",
    r"Get-LocalUser",
    r"Get-ComputerInfo",
    r"whoami",
    r"hostname\.exe",
    r"Email",
    r"Mail",
]
CODE_RE = re.compile(
    r"(?<![\w-])(?:" + "|".join(BANNED_CODE) + r")(?![\w])", re.IGNORECASE
)

# Identifier field names, compared lowercased with non-letters removed.
BANNED_FIELDS = {
    "computername",
    "machinename",
    "hostname",
    "dnshostname",
    "username",
    "user",
    "owner",
    "fullname",
    "macaddress",
    "mac",
    "serial",
    "serialnumber",
    "identifyingnumber",
    "uuid",
    "guid",
    "ipaddress",
    "ip",
    "ipv4",
    "ipv6",
    "domain",
    "workgroup",
    "sid",
    "email",
    "productkey",
    "productid",
    "installid",
    "installdate",
    "installlocation",
    "path",
    "profilepath",
    "netconnectionid",
    "pnpdeviceid",
    "deviceid",
    "registereduser",
    "organization",
    "identifiersincluded",
    "host",
}


def norm(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", name.lower())


def walk_keys(node: object, out: set[str]) -> None:
    if isinstance(node, dict):
        for k, v in node.items():
            out.add(k)
            walk_keys(v, out)
    elif isinstance(node, list):
        for v in node:
            walk_keys(v, out)


def schema_fields(node: object, out: set[str]) -> None:
    if isinstance(node, dict):
        for k, v in node.get("properties", {}).items():
            out.add(k)
            schema_fields(v, out)
        for key in ("items",):
            if key in node:
                schema_fields(node[key], out)


def main() -> int:
    errors: list[str] = []
    scripts = sorted(SCANNER.rglob("*.ps1"))
    if not scripts:
        errors.append("no scanner scripts found")

    output_fields: set[str] = set()
    for script in scripts:
        rel = script.relative_to(ROOT)
        text = script.read_text(encoding="utf-8")
        # Blank out <# ... #> help blocks (keeping line numbers); code and strings are checked.
        text = re.sub(
            r"<#.*?#>", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.DOTALL
        )
        for n, line in enumerate(text.splitlines(), 1):
            code = line.split("#", 1)[0]
            for m in CODE_RE.finditer(code):
                errors.append(f"{rel}:{n}: identifier source '{m.group(0)}'")
            fm = re.match(r"^\s*([A-Za-z][A-Za-z0-9]*)\s*=\s*\S", code)
            if fm:
                output_fields.add(fm.group(1))

    schema = json.loads(SCHEMA.read_text(encoding="utf-8"))
    sample = json.loads(SAMPLE.read_text(encoding="utf-8"))
    declared: set[str] = set()
    schema_fields(schema, declared)
    sample_keys: set[str] = set()
    walk_keys(sample, sample_keys)

    for label, names in (
        ("schema", declared),
        ("example output", sample_keys),
        ("script output", output_fields),
    ):
        for name in sorted(names):
            if norm(name) in BANNED_FIELDS:
                errors.append(f"{label}: identifier field '{name}'")

    for name in sorted(output_fields - declared):
        errors.append(
            f"script output field '{name}' is not declared in {SCHEMA.relative_to(ROOT)}"
        )

    try:
        from jsonschema import Draft202012Validator  # type: ignore[import-untyped]
    except ImportError:
        errors.append("jsonschema is not installed; cannot validate the example output")
    else:
        for err in Draft202012Validator(schema).iter_errors(sample):
            errors.append(f"example output: {err.message}")

    if errors:
        for e in errors:
            print(f"FAIL: {e}")
        print(f"FAILED: {len(errors)} problem(s)")
        return 1
    print(
        f"OK: {len(scripts)} script(s), {len(output_fields)} output field(s), example output valid"
    )
    print("PASSED: scanner privacy check")
    return 0


if __name__ == "__main__":
    sys.exit(main())
