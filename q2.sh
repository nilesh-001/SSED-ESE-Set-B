#!/bin/sh
set -eu

cd "$(dirname "$0")"
kubectl --context=minikube get namespace food-ordering >/dev/null

apply_configmap() {
  name=$1
  shift
  kubectl --context=minikube -n food-ordering create configmap "$name" "$@" \
    --dry-run=client -o yaml |
    kubectl --context=minikube apply -f -
}

apply_configmap scrape-config --from-file=prometheus.yml=prometheus/prometheus.yml
apply_configmap provisioning \
  --from-file=source.yaml=grafana/source.yaml \
  --from-file=provider.yaml=grafana/provider.yaml \
  --from-file=alert.yaml=grafana/alert.yaml
apply_configmap dashboard --from-file=dashboard.json=grafana/dashboard.json

if ! kubectl --context=minikube -n food-ordering get secret grafana-auth >/dev/null 2>&1; then
  password=$(openssl rand -hex 24)
  kubectl --context=minikube -n food-ordering create secret generic grafana-auth \
    --from-literal=password="$password" --dry-run=client -o yaml |
    kubectl --context=minikube apply -f -
  unset password
fi

kubectl --context=minikube apply -f monitoring/prometheus.yaml
kubectl --context=minikube apply -f monitoring/grafana.yaml
kubectl --context=minikube -n food-ordering rollout restart deployment/prometheus deployment/grafana
kubectl --context=minikube -n food-ordering rollout status deployment/prometheus --timeout=300s
kubectl --context=minikube -n food-ordering rollout status deployment/grafana --timeout=300s
kubectl --context=minikube -n food-ordering get pods,svc
