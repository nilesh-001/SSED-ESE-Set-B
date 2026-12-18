#!/bin/sh
set -eu

cd "$(dirname "$0")"
kubectl --context=minikube get nodes >/dev/null

kubectl --context=minikube apply -f k8s/00-namespace.yaml
kubectl --context=minikube apply -f k8s/01-configmap.yaml

if ! kubectl --context=minikube -n food-ordering get secret mysql-auth >/dev/null 2>&1; then
  app_password=$(openssl rand -hex 24)
  root_password=$(openssl rand -hex 24)
  kubectl --context=minikube -n food-ordering create secret generic mysql-auth \
    --from-literal=MYSQL_USER=food \
    --from-literal=MYSQL_PASSWORD="$app_password" \
    --from-literal=MYSQL_ROOT_PASSWORD="$root_password" \
    --dry-run=client -o yaml |
    kubectl --context=minikube apply -f -
  unset app_password root_password
fi

kubectl --context=minikube apply -f k8s/03-database-pvc.yaml
kubectl --context=minikube apply -f k8s/04-database.yaml
kubectl --context=minikube -n food-ordering rollout status deployment/mysql --timeout=360s

for component in backend frontend; do
  image="docker.io/nilesh0111/ssed-ese-set-b-$component:1.0"
  docker build --progress=plain -t "$image" "$component"
  minikube image load "$image" --profile=minikube
done

kubectl --context=minikube apply -f k8s/05-backend.yaml
kubectl --context=minikube apply -f k8s/06-frontend.yaml
kubectl --context=minikube -n food-ordering rollout restart deployment/backend deployment/frontend
kubectl --context=minikube -n food-ordering rollout status deployment/backend --timeout=240s
kubectl --context=minikube -n food-ordering rollout status deployment/frontend --timeout=120s
kubectl --context=minikube -n food-ordering get pods,svc,pvc
