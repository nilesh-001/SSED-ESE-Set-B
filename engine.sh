#!/bin/sh
set -eu

for tool in docker minikube kubectl; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Required command not found: $tool" >&2
    exit 1
  fi
done

if ! docker info >/dev/null 2>&1; then
  echo "Docker Desktop is not running. Start it, then rerun this script." >&2
  exit 1
fi

minikube start \
  --profile=minikube \
  --driver=docker \
  --cpus="${MINIKUBE_CPUS:-4}" \
  --memory="${MINIKUBE_MEMORY:-4096}"

kubectl --context=minikube wait --for=condition=Ready node --all --timeout=180s
kubectl --context=minikube get nodes
