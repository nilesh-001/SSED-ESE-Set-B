# Deploy and monitor Campus Eats — SSED ESE Set B

- **Name:** Nilesh Singh Yadav
- **University roll number:** 202401100400129
- **GitHub:** [nilesh-001](https://github.com/nilesh-001)
- **Fork:** <https://github.com/nilesh-001/SSED-ESE-Set-B>
- **Docker Hub:** [nilesh0111](https://hub.docker.com/u/nilesh0111)

## Deployment details

- **Cluster:** Minikube using the Docker Desktop driver on macOS/Apple Silicon.
- **Application access:** `http://127.0.0.1:18081/` while the frontend port-forward is running.
- **Backend image:** `docker.io/nilesh0111/ssed-ese-set-b-backend:1.0` — registry publication pending.
- **Frontend image:** `docker.io/nilesh0111/ssed-ese-set-b-frontend:1.0` — registry publication pending.
- **Verified locally:** app order flow, MySQL PVC persistence after pod restart,
  Prometheus target/queries, Grafana dashboard provisioning, and alert-rule
  provisioning.
- **Not yet verified:** alert Pending/Firing transition, fresh screenshots, and
  public Docker Hub image pulls.

## Summary

- Containerize the Angular frontend and Spring Boot backend.
- Deploy the frontend, backend, and persistent MySQL database in the
  `food-ordering` namespace.
- Expose the frontend with a NodePort Service and use port-forwarding for
  reliable macOS access.
- Scrape Spring Boot Actuator metrics with Prometheus and provision a Grafana
  performance dashboard and p95 latency alert.

## Before opening the pull request

Publish both images, run the controlled alert test, capture fresh screenshots,
and add those links before submitting. The pull request URL is intentionally
not filled in; no pull request has been created.
