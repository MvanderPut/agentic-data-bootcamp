#!/usr/bin/env bash
# Installs the lab tools that the dev container features don't provide.
# A failing step prints a warning and the others still run, so the codespace always opens.
set -uo pipefail
cd "$(dirname "$0")/.."

failed=0
step() {
  local name="$1"
  shift
  echo "==> $name"
  if ! "$@"; then
    echo "WARNING: $name failed. Run '$*' in a terminal to retry." >&2
    failed=1
  fi
}

if command -v pipx >/dev/null 2>&1; then
  step "Fabric CLI (fab)" pipx install ms-fabric-cli
else
  step "Fabric CLI (fab)" python -m pip install --user ms-fabric-cli
fi
step "Power BI report CLI (Lab 02)" npm install -g --no-audit --no-fund @microsoft/powerbi-report-authoring-cli
step "Python packages (Lab 05)" python -m pip install --user --quiet -r labs/05-db-ai-engineering/workload/requirements.txt

echo
if [ "$failed" -eq 0 ]; then
  echo "Lab tools are ready. Open your lab's folder, then sign in with: az login --use-device-code"
else
  echo "Some lab tools failed to install; see the warnings above." >&2
fi
