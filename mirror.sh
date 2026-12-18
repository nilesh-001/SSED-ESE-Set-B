#!/bin/sh
set -eu

# Optional fallback when Docker Hub rate-limits the build or Minikube pulls.
docker pull mirror.gcr.io/library/node:22-alpine
docker tag mirror.gcr.io/library/node:22-alpine node:22-alpine
docker pull mirror.gcr.io/library/mysql:8.4
docker tag mirror.gcr.io/library/mysql:8.4 mysql:8.4
minikube image load mysql:8.4 --profile=minikube
