#!/usr/bin/env bash
# Build-time companion: deploy the Solar System Helm chart to EKS.
# Rebuilt services receive IMAGE_TAG. Unchanged services keep their live tags.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

AWS_REGION="${AWS_REGION:-ap-south-1}"
EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-aaqib-argocd-cluster}"
IMAGE_TAG="${IMAGE_TAG:?IMAGE_TAG is required}"
CHART_DIR="${CHART_DIR:-}"
HELM_RELEASE="${HELM_RELEASE:-solar-system}"
HELM_NAMESPACE="${HELM_NAMESPACE:-solar-system}"
SERVICES_JSON="${SERVICES_JSON:-}"
ALL_SERVICES=(sun earth moon mars jupiter frontend)

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

need aws
need kubectl
need helm
need python3

if [[ -z "$CHART_DIR" ]]; then
  if [[ -d "${ROOT}/../argocd-solar-system-deployments/solar-system" ]]; then
    CHART_DIR="${ROOT}/../argocd-solar-system-deployments/solar-system"
  else
    echo "Helm chart not found. Set CHART_DIR to the solar-system chart directory." >&2
    exit 1
  fi
fi

UPDATED_SERVICES=()
if [[ -n "$SERVICES_JSON" ]]; then
  while IFS= read -r service; do
    [[ -n "$service" ]] && UPDATED_SERVICES+=("$service")
  done < <(python3 -c 'import json,os; print("\n".join(json.loads(os.environ["SERVICES_JSON"])))')
else
  UPDATED_SERVICES=("${ALL_SERVICES[@]}")
fi

was_updated() {
  local candidate="$1"
  local service
  for service in "${UPDATED_SERVICES[@]}"; do
    [[ "$service" == "$candidate" ]] && return 0
  done
  return 1
}

current_tag() {
  local service="$1"
  local image
  image="$(kubectl get deploy "$service" -n "$service" -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)"
  if [[ -n "$image" && "$image" == *:* ]]; then
    printf '%s\n' "${image##*:}"
  fi
}

echo "Using cluster ${EKS_CLUSTER_NAME} in ${AWS_REGION}"
aws eks update-kubeconfig --name "$EKS_CLUSTER_NAME" --region "$AWS_REGION" >/dev/null

HELM_ARGS=(
  upgrade --install "$HELM_RELEASE" "$CHART_DIR"
  --namespace "$HELM_NAMESPACE"
  --create-namespace
  --wait
  --timeout 5m
)

for service in "${ALL_SERVICES[@]}"; do
  tag=""
  if was_updated "$service"; then
    tag="$IMAGE_TAG"
  else
    tag="$(current_tag "$service")"
  fi

  if [[ -n "$tag" ]]; then
    echo "Setting ${service} image tag to ${tag}"
    HELM_ARGS+=(--set "services.${service}.image.tag=${tag}")
  else
    echo "No live tag for ${service}; using chart values"
  fi
done

helm lint "$CHART_DIR"
helm "${HELM_ARGS[@]}"

echo
helm status "$HELM_RELEASE" --namespace "$HELM_NAMESPACE"
echo
kubectl get deploy,svc -n sun -n earth -n moon -n mars -n jupiter -n frontend

NODE_PORT="$(kubectl get svc frontend -n frontend -o jsonpath='{.spec.ports[0].nodePort}')"
echo
echo "Open the app with a node public IP:"
kubectl get nodes -o jsonpath='{range .items[*]}  http://{.status.addresses[?(@.type=="ExternalIP")].address}:'"${NODE_PORT}"'/{"\n"}{end}'
