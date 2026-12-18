# Campus Eats — SSED ESE Set B

- **Student:** Nilesh Singh Yadav
- **Roll number:** 202401100400129
- **GitHub:** [nilesh-001](https://github.com/nilesh-001)
- **Docker Hub:** [nilesh0111](https://hub.docker.com/u/nilesh0111)

Angular 18 → Nginx → Spring Boot 3.3.5 → MySQL 8.4, deployed in the
`food-ordering` namespace. Prometheus scrapes Spring Boot Actuator; Grafana
provisions the performance dashboard and latency alert.

## Requirements and registry status

The assignment requires building **and pushing** both application images to
Docker Hub or another accessible registry. The deployment scripts below build
the images locally and load them into Minikube. They do not publish them.
Publishing is a manual submission step; no registry credentials are stored in
this repository.

The intended image names are:

- `docker.io/nilesh0111/ssed-ese-set-b-backend:1.0`
- `docker.io/nilesh0111/ssed-ese-set-b-frontend:1.0`

The Kubernetes frontend Service is `NodePort` 30080, as allowed by the
assignment. On macOS with Minikube's Docker driver, use the included
`kubectl port-forward` helper for reliable localhost access; the Service
remains a NodePort in the cluster.

## Install prerequisites (macOS, Apple Silicon)

Install Docker Desktop if needed, then install the command-line tools:

```sh
brew install --cask docker
brew install minikube kubectl node
open -a Docker
docker info
```

In Docker Desktop, allow at least 4 CPUs and 4 GiB of memory. Wait for Docker
Desktop to finish starting before continuing.

## Q1 — Build and deploy

Run these commands from the repository root. `engine.sh` starts or reuses the
Minikube `minikube` profile with Docker Desktop as its driver. Override its
resource defaults with `MINIKUBE_CPUS` or `MINIKUBE_MEMORY` if needed.

```sh
sh engine.sh
sh q1.sh
kubectl --context=minikube -n food-ordering get pods,svc,pvc
```

If a Docker Hub rate limit prevents the initial MySQL image pull, run
`sh mirror.sh` and then rerun `sh q1.sh`.

`q1.sh` builds the existing backend and frontend Dockerfiles, tags the images
with the names above, loads them into Minikube, and applies the namespace,
ConfigMap, generated Secret, MySQL PVC/Deployment/Service, and application
Deployments/Services. It creates random database credentials only if the
`mysql-auth` Secret does not already exist. It does not delete the namespace or
PVC. Do not apply `k8s/02-secret.yaml` directly; it is a placeholder template,
not a credential source.

The backend build uses the Google-hosted Maven Central mirror configured in
`backend/maven-settings.xml`; this environment received HTTP 429 responses from
the default Maven Central endpoints.

The MySQL data PVC is `ReadWriteOnce`, requests 1 GiB, and is retained when
deployments are reapplied. The backend and frontend use ClusterIP and NodePort
Services respectively. Backend startup, readiness, and liveness probes use
`/health`; app resource requests and limits are in their Deployment manifests.

### Publish images (required by the assignment; not performed by this workflow)

Create public Docker Hub repositories named `ssed-ese-set-b-backend` and
`ssed-ese-set-b-frontend` under `nilesh0111`. To publish multi-architecture
images, sign in with Docker's interactive prompt and run:

```sh
docker login --username nilesh0111
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker.io/nilesh0111/ssed-ese-set-b-backend:1.0 --push backend
docker buildx build --platform linux/amd64,linux/arm64 \
  -t docker.io/nilesh0111/ssed-ese-set-b-frontend:1.0 --push frontend
```

Do not put a Docker Hub password or access token in this repository. Registry
publication and verification of the public image links are still outstanding.

## Local access and application smoke test

Run one command in each separate terminal and leave those terminals open:

```sh
sh ports.sh frontend
sh ports.sh backend
sh ports.sh prometheus
sh ports.sh grafana
```

| Service | Local URL |
|---|---|
| Campus Eats | <http://127.0.0.1:18081/> |
| Menu API | <http://127.0.0.1:18081/api/menu> |
| Backend health | <http://127.0.0.1:18080/health> |
| Actuator metrics | <http://127.0.0.1:18080/actuator/prometheus> |
| Prometheus targets / queries | <http://127.0.0.1:19090/targets> · <http://127.0.0.1:19090/graph> |
| Grafana | <http://127.0.0.1:13000/> |

With the frontend forward running, verify the health check, menu, and a
database-backed order:

```sh
node verify.cjs
```

The script prints the newly generated order ID. Check that order in MySQL with:

```sh
sh proof.sh FOOD-00000000-0000-0000-0000-000000000000
```

Replace the example ID with the ID printed by `node verify.cjs`.

To manually verify PVC persistence, run the proof command, restart only the
MySQL Deployment, wait for it to be ready, and run the same proof command again:

```sh
kubectl --context=minikube -n food-ordering rollout restart deployment/mysql
kubectl --context=minikube -n food-ordering rollout status deployment/mysql --timeout=180s
sh proof.sh FOOD-00000000-0000-0000-0000-000000000000
```

Replace the example ID with the same ID used for the first proof check.

## Q2 — Prometheus, Grafana, and alerting

After Q1, apply the scrape configuration and monitoring deployments:

```sh
sh q2.sh
```

The Prometheus target is `backend.food-ordering.svc.cluster.local:8080` at
`/actuator/prometheus`, scraped every 10 seconds. Grafana provisions its
Prometheus data source, the **Food Ordering Application Performance**
dashboard, and the p95 alert. Grafana's admin password is generated in a
Kubernetes Secret. Retrieve it only when needed and keep it out of screenshots:

```sh
kubectl --context=minikube -n food-ordering get secret grafana-auth \
  -o 'jsonpath={.data.password}' | base64 -D
```

Once the Prometheus and Grafana port forwards are running, verify the target,
dashboard, alert configuration, and queries:

```sh
node verify.cjs monitor
```

The dashboard includes request rate, p95 latency, 5xx rate, and backend scrape
availability. The alert requires p95 above one second for two minutes and
minimum API traffic; it evaluates every 10 seconds. Query 1's request traffic
includes all instrumented HTTP routes, including probes.

### Results verified on this Mac

On 18 December 2026, the app was built as `linux/arm64` images and deployed to
Minikube. The frontend rendered the three menu items and submitted an order;
the same order remained in MySQL after restarting its Deployment, with the PVC
Bound. The Prometheus backend target reported `up`; the request-rate and p95
queries returned samples, while the 5xx query had no series because this smoke
test generated no server errors. The Grafana API returned the provisioned
dashboard with all four panels and the `food-p95` rule.

The controlled latency/error exercise was not run, so an alert transition to
Pending/Firing has **not** been verified in this Minikube deployment. Fresh
Minikube screenshots have also not yet been captured.

Run the following PromQL in Prometheus after generating application traffic:

```promql
sum(rate(http_server_requests_seconds_count[5m]))

histogram_quantile(
  0.95,
  sum by (le) (
    rate(http_server_requests_seconds_bucket[5m])
  )
)

sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m]))
```

### Optional controlled alert test

`exercise.sh` creates a temporary MySQL trigger and inserts deliberate test
orders for several minutes. It drops the trigger on normal exit or interruption,
but leaves those test order rows in the database. Run it only when you intend to
alter the lab database and have the Grafana port forward running:

```sh
sh exercise.sh
```

Then inspect the Grafana alert page and confirm its state changes. The test is
not run automatically by deployment or verification scripts.

## Evidence and submission checklist

The existing files in `evidence/` are not refreshed by these Minikube scripts.
They describe a previous Linux/K3s workflow and must not be presented as proof
of a Minikube run. After you run and verify this setup, capture your own
screenshots and command output under `evidence/minikube/` and update this
section with only results you personally observed.

Before final submission:

- Publish both Docker Hub images and add their public links.
- Verify the Minikube pods, Services, and Bound PVC.
- Verify the menu/order flow and order persistence.
- Verify the Prometheus target is UP, dashboard panels contain data, and alert
  configuration/evaluation is visible.
- Add your own screenshots and output; do not reuse another student's evidence.
- Complete the PR description and Moodle submission. No commit, Git push, or PR
  is performed by these local scripts.

The paper's general instructions mention Set A once, but its title, tasks, and
this project are Set B.
