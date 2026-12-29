#!/usr/bin/env bash
# Resolve the GitOps deployments repository used by local scripts.
set -euo pipefail

APP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [[ -n "${DEPLOYMENTS_DIR:-}" ]]; then
  CANDIDATE="$DEPLOYMENTS_DIR"
elif [[ -d "${APP_ROOT}/../argocd-solar-system-deployments" ]]; then
  CANDIDATE="${APP_ROOT}/../argocd-solar-system-deployments"
else
  echo "Deployments repository not found." >&2
  echo "Clone https://github.com/aaqibShaikh199/argocd-solar-system-deployments.git next to this repo," >&2
  echo "or set DEPLOYMENTS_DIR to that clone." >&2
  exit 1
fi

cd "$CANDIDATE"
pwd
