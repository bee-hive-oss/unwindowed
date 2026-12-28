#!/bin/sh
# Single entry point for unwindowed checks. Honeypot and the pickup gate run this
# via repo-index.toml [tests] command = "./check.sh".
#
# Runs, in order:
#   1) knowledge-base   python3 scripts/validate-knowledge-base.py
#   2) yaml-lint        yamllint -c .yamllint.yaml --strict .
#   3) scanner-lint     pwsh -NoLogo -NoProfile -File ./scripts/lint-scanner.ps1
#
# There are no pytest test files in this repo, so pytest is not invoked.
# yamllint --strict makes warnings fail. PSScriptAnalyzer treats warnings as failures.
#
# Usage:
#   ./check.sh              run all three suites
#
# If python3, yamllint or pwsh is not on PATH, or jsonschema/PyYAML cannot be
# imported, everything runs in a rootless podman container built from
# ./Containerfile. No root needed.

set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$ROOT"

IN_CONTAINER=0

usage() {
	sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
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
	python3 -c "import jsonschema, yaml" >/dev/null 2>&1
}

IMAGE_NAME="localhost/unwindowed-check:latest"

if { ! have_cmd python3 || ! have_cmd yamllint || ! have_cmd pwsh || ! python_deps_ok; } && [ "$IN_CONTAINER" -eq 0 ]; then
	if ! have_cmd podman; then
		echo "python3, yamllint, pwsh or the requirements-ci.txt packages are not ready, and podman is not available to run ./Containerfile" >&2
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
	echo "python packages from requirements-ci.txt (jsonschema, yaml) cannot be imported" >&2
	exit 2
fi

export PYTHONDONTWRITEBYTECODE=1

fail() {
	echo "check.sh: FAIL: $*" >&2
	exit 1
}

run_suite() {
	name=$1
	shift
	log "$name: $*"
	set +e
	out=$("$@" 2>&1)
	status=$?
	set -e
	printf '%s\n' "$out"
	if [ "$status" -ne 0 ]; then
		fail "$name: command exited $status"
	fi
}

log "unwindowed check in $ROOT"

run_suite knowledge-base python3 scripts/validate-knowledge-base.py
run_suite yaml-lint yamllint -c .yamllint.yaml --strict .
run_suite scanner-lint pwsh -NoLogo -NoProfile -File ./scripts/lint-scanner.ps1

echo "==> all checks passed"
