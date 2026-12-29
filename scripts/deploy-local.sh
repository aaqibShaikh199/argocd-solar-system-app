#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DEPLOYMENTS_DIR="$("$ROOT/scripts/deployments-dir.sh")"

./scripts/build-local.sh

for service in sun earth moon mars jupiter frontend; do
  kubectl apply -k "${DEPLOYMENTS_DIR}/manifests/${service}/overlays/minikube"
done

echo
echo "Waiting for rollouts..."
for service in sun earth moon mars jupiter frontend; do
  kubectl rollout status "deployment/${service}" -n "${service}" --timeout=120s
done

echo
echo "Open the app with:"
echo "  minikube service frontend -n frontend"
