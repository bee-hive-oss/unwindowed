FROM docker.io/library/python:3.15.2-slim-trixie@sha256:fd2aef5e0d8438208de9fe154ab5b331a2428fc0c9838d41611e611fd7a80d85

# Tools for ./check.sh: Python 3.15.2 matches .python-version, packages match
# requirements-ci.txt, and PowerShell 7.6.10 matches .pwsh-version, plus
# PSScriptAnalyzer 1.25.0 for scripts/lint-scanner.ps1.
COPY requirements-ci.txt /tmp/requirements-ci.txt
RUN pip install --no-cache-dir --disable-pip-version-check --root-user-action=ignore -r /tmp/requirements-ci.txt \
    && rm -f /tmp/requirements-ci.txt \
    && ln -sf python3 /usr/local/bin/python \
    && python3 --version && yamllint --version && pytest --version \
    && python3 -c "import jsonschema, yaml"

ARG PWSH_VERSION=7.6.10
ARG PWSH_SHA256=e261cabc91c78a9afe8d1e5f24731ab0d38204735ab2ec94b0af55102652e10d
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl libicu76 \
    && curl -fsSL -o /tmp/pwsh.tar.gz "https://github.com/PowerShell/PowerShell/releases/download/v${PWSH_VERSION}/powershell-${PWSH_VERSION}-linux-x64.tar.gz" \
    && echo "${PWSH_SHA256}  /tmp/pwsh.tar.gz" | sha256sum -c \
    && mkdir -p /opt/microsoft/powershell/7 \
    && tar -xzf /tmp/pwsh.tar.gz -C /opt/microsoft/powershell/7 \
    && ln -s /opt/microsoft/powershell/7/pwsh /usr/local/bin/pwsh \
    && rm -f /tmp/pwsh.tar.gz \
    && rm -rf /var/lib/apt/lists/* \
    && pwsh --version

# Network is off when the tests run, so the analyzer module is installed at build time.
RUN pwsh -NoLogo -NoProfile -Command "Install-Module -Name PSScriptAnalyzer -RequiredVersion 1.25.0 -Scope AllUsers -Force -SkipPublisherCheck; if (-not (Get-Module -ListAvailable PSScriptAnalyzer | Where-Object Version -eq '1.25.0')) { throw 'PSScriptAnalyzer 1.25.0 is not available' }"

ENV PYTHONDONTWRITEBYTECODE=1

WORKDIR /work
