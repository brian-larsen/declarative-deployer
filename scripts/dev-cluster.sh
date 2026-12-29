#!/usr/bin/env bash
# Local test cluster for the Declarative Deployer (XPLAT-18).
# Usage: scripts/dev-cluster.sh up|down|status
# The deployer never applies to this cluster; it exists for `kubectl apply --dry-run=server`.
set -euo pipefail

CLUSTER_NAME="deployer-dev"
CONTEXT="kind-${CLUSTER_NAME}"
NODE_IMAGE="kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
CNPG_VERSION="1.31.0"
CNPG_MANIFEST="https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-1.31/releases/cnpg-${CNPG_VERSION}.yaml"
CONFIG="$(cd "$(dirname "$0")/.." && pwd)/dev-cluster/kind-config.yaml"

cluster_exists() { kind get clusters 2>/dev/null | grep -qx "$CLUSTER_NAME"; }

up() {
  docker info >/dev/null 2>&1 || { echo "Docker is not running. Start Docker Desktop and retry." >&2; exit 1; }
  if cluster_exists; then
    echo "Cluster ${CLUSTER_NAME} already exists; skipping create."
  else
    kind create cluster --config "$CONFIG" --image "$NODE_IMAGE"
  fi
  kubectl --context "$CONTEXT" apply --server-side -f "$CNPG_MANIFEST"
  kubectl --context "$CONTEXT" -n cnpg-system rollout status deployment/cnpg-controller-manager --timeout=180s
  echo "Ready: context ${CONTEXT}, CloudNativePG ${CNPG_VERSION}."
}

down() {
  if cluster_exists; then kind delete cluster --name "$CLUSTER_NAME"; else echo "No cluster ${CLUSTER_NAME}."; fi
}

status() {
  cluster_exists || { echo "Cluster ${CLUSTER_NAME}: not running"; exit 1; }
  kubectl --context "$CONTEXT" -n cnpg-system get deployment cnpg-controller-manager
}

case "${1:-}" in
  up) up ;; down) down ;; status) status ;;
  *) echo "Usage: $0 up|down|status" >&2; exit 2 ;;
esac
