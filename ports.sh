#!/bin/sh
set -eu

case "${1:-frontend}" in
  frontend) service=frontend; local_port=18081; service_port=80 ;;
  backend) service=backend; local_port=18080; service_port=8080 ;;
  prometheus) service=prometheus; local_port=19090; service_port=9090 ;;
  grafana) service=grafana; local_port=13000; service_port=3000 ;;
  *)
    echo "Usage: sh ports.sh [frontend|backend|prometheus|grafana]" >&2
    exit 2
    ;;
esac

exec kubectl --context=minikube -n food-ordering port-forward \
  --address=127.0.0.1 "service/$service" "$local_port:$service_port"
