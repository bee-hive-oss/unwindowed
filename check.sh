#!/bin/sh
# Single entry point for unwindowed proofs on the laptop (Forgejo). Needs no ci/shared submodule.
#
# Runs, in order, the four suites below from ci/config.toml, and enforces the exact
# counts that file declares (nothing is hardcoded here):
#   1) knowledge-base   run command, exit 0, every `expect` line count exact
#   2) yaml-lint        run command, exit 0, every `expect` line count exact
#   3) scanner-lint     run command, exit 0, every `expect` line count exact
#   4) scanner-privacy  run command, exit 0, every `expect` line count exact
#
# Usage:
#   ./check.sh              run all four suites
#
# If python3, yamllint or pwsh is not on PATH, or the Python packages from
# ci/python.lock cannot be imported, everything runs in a rootless podman
# container built from ./Containerfile. No root needed.

set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$ROOT"

IN_CONTAINER=0

usage() {
	sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
}

for arg in "$@"; do
	case "$arg" in
		--in-container) IN_CONTAINER=1 ;;
		-h|--help) usage; exit 0 ;;
		*)
			echo "unknown option: $arg" >&2
			usage >&2
			exit 2
			;;
	esac
done

log() {
	printf '==> %s\n' "$*"
}

have_cmd() {
	command -v "$1" >/dev/null 2>&1
}

python_deps_ok() {
	# jsonschema and PyYAML are required by the knowledge-base and scanner-privacy suites.
	python3 -c "import jsonschema, yaml" >/dev/null 2>&1
}

IMAGE_NAME="localhost/unwindowed-check:latest"

if { ! have_cmd python3 || ! have_cmd yamllint || ! have_cmd pwsh || ! python_deps_ok; } && [ "$IN_CONTAINER" -eq 0 ]; then
	if ! have_cmd podman; then
		echo "python3, yamllint, pwsh or the ci/python.lock packages are not ready, and podman is not available to run ./Containerfile" >&2
		exit 2
	fi
	log "building rootless podman image ${IMAGE_NAME} from Containerfile"
	podman build -t "$IMAGE_NAME" -f "$ROOT/Containerfile" "$ROOT"
	exec podman run --rm --network=none --userns=keep-id \
		-e HOME=/tmp \
		-v "$ROOT:/work:rw" -w /work \
		"$IMAGE_NAME" ./check.sh --in-container
fi
for tool in python3 yamllint pwsh; do
	if ! have_cmd "$tool"; then
		echo "$tool is not on PATH inside the container" >&2
		exit 2
	fi
done
if ! python_deps_ok; then
	echo "python packages from ci/python.lock (jsonschema, yaml) cannot be imported" >&2
	exit 2
fi

# ci/config.toml commands call `python`, not `python3`.
SHIM=
if ! have_cmd python; then
	SHIM=$(mktemp -d)
	ln -s "$(command -v python3)" "$SHIM/python"
	PATH="$SHIM:$PATH"
	export PATH
fi

export PYTHONDONTWRITEBYTECODE=1

log "unwindowed check in $ROOT"
# shellcheck disable=SC2093
python3 - <<'PY'
import os
import re
import shutil
import subprocess
import sys
import tomllib

SUITES = ("knowledge-base", "yaml-lint", "scanner-lint", "scanner-privacy")

with open("ci/config.toml", "rb") as f:
    cfg = tomllib.load(f)
by_name = {s.get("name"): s for s in cfg.get("suite", [])}

for key, value in (cfg.get("switches") or {}).items():
    if isinstance(key, str) and isinstance(value, bool):
        os.environ[f"CI_SWITCH_{key.upper()}"] = "1" if value else "0"


def fail(msg):
    print(f"check.sh: FAIL: {msg}", file=sys.stderr)
    sys.exit(1)


for name in SUITES:
    suite = by_name.get(name)
    if suite is None or not suite.get("run"):
        fail(f"suite {name!r} (or its run command) is missing from ci/config.toml")
    if not suite.get("expect") and not suite.get("counts"):
        fail(f"suite {name!r} declares no exact count in ci/config.toml")
    print(f"==> {name}: {suite['run']}", flush=True)
    bash = shutil.which("bash")
    if bash:
        argv = [bash, "-o", "pipefail", "-c", suite["run"]]
    else:
        argv = ["sh", "-c", suite["run"]]
    p = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    out = p.stdout
    sys.stdout.write(out)
    if p.returncode != 0:
        fail(f"{name}: command exited {p.returncode}")
    for exp in suite.get("expect", []):
        got = len(re.findall(exp["match"], out, re.M))
        if got != exp["count"]:
            fail(f"{name}: expected {exp['count']} lines matching {exp['match']!r}, got {got}")
        print(f"==> {name}: {got} lines match {exp['match']!r} (expected {exp['count']})")
    counts = suite.get("counts")
    if counts:
        m = re.search(r"^Ran (\d+) tests? in ", out, re.M)
        if not m:
            fail(f"{name}: no 'Ran N tests' line in the output")
        ran = int(m.group(1))
        s = re.search(r"^OK \(skipped=(\d+)\)$", out, re.M)
        skipped = int(s.group(1)) if s else 0
        if not re.search(r"^OK( \(skipped=\d+\))?$", out, re.M):
            fail(f"{name}: unittest did not report OK")
        passed = ran - skipped
        if passed != counts["passed"] or skipped != counts["skipped"]:
            fail(f"{name}: expected passed={counts['passed']} skipped={counts['skipped']}, "
                 f"got passed={passed} skipped={skipped}")
        print(f"==> {name}: passed={passed} skipped={skipped} (expected passed={counts['passed']} skipped={counts['skipped']})")

print("==> all checks passed")
PY
status=$?
if [ -n "$SHIM" ]; then
	rm -rf "$SHIM"
fi
exit "$status"
