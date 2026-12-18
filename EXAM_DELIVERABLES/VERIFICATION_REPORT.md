# Final Verification Report â€” SSED ESE Set-A

- **Student Name:** Mayank Chaudhary
- **University Roll Number:** 202401100300152
- **Program / Branch:** B.Tech â€” CSE AI - C
- **Date:** 2026-12-18
- **Cluster:** `kind-bookstore-cluster` (Kubernetes `v1.31.2`, Docker Engine `29.9.3`)
- **Automated Verification Suite:** `verify-set-a.ps1` â€” **16 PASSED | 0 FAILED (100%)**

---

## 1. Requirement-by-Requirement Verification Matrix

### Question 1 â€” Containerization & Kubernetes Deployment (50 Marks)

| Check ID | Requirement | Status | Execution Evidence |
|---|---|---|---|
| **Q1.A.1** | Frontend multi-stage Dockerfile & Backend optimized Dockerfile | **PASS** | `frontend/Dockerfile` (2 stages: `node:20-alpine` -> `nginx:1.27-alpine`, 73.8 MB); `backend/Dockerfile` (2 stages: `node:20-alpine`, non-root `USER node`, `/health` HEALTHCHECK, 219 MB). |
| **Q1.A.2** | Build, tag, and push both images to Docker Hub | **PASS** | Pushed `chaudharymayank2544/bookstore-backend:1.0.0` (digest `sha256:39269198...`) and `chaudharymayank2544/bookstore-frontend:1.0.0` (digest `sha256:9900876d...`); verified live via `docker manifest inspect`. |
| **Q1.A.3** | Backend receives PostgreSQL connection string via env vars & Compose valid | **PASS** | `DATABASE_URL` assembled from ConfigMap + Secret env vars; `docker compose config --quiet` passed with 0 errors. |
| **Q1.B.1** | Namespace `bookstore` created | **PASS** | `kubectl get ns bookstore` -> `Active`. |
| **Q1.B.2** | ConfigMap (`bookstore-config`) & Secret (`bookstore-secret`) + K8s Service DNS | **PASS** | `POSTGRES_HOST=postgres.bookstore.svc.cluster.local`, `POSTGRES_PORT=5432`, `POSTGRES_DB=bookstore`, `PORT=3000`; Secret stores `POSTGRES_USER` and `POSTGRES_PASSWORD`. |
| **Q1.B.3** | PostgreSQL PVC (`postgres-pvc`) persistence | **PASS** | `kubectl get pvc -n bookstore` -> `postgres-pvc Bound 1Gi RWO standard`. |
| **Q1.B.4** | Deployments (`postgres`, `backend`, `frontend`) Running & Ready | **PASS** | `postgres` 1/1 Ready, `backend` 2/2 Ready, `frontend` 2/2 Ready (`kubectl get pods -n bookstore`). |
| **Q1.B.5** | Services (`ClusterIP` for postgres & backend, `NodePort` for frontend), Ingress, HPA | **PASS** | `postgres` ClusterIP 5432, `backend` ClusterIP 3000, `frontend` NodePort 80:30080, `bookstore-ingress` created, `backend-hpa` created (2..5 replicas, 70% CPU). |
| **Q1.B.6** | CPU/memory requests & limits and `/health` liveness & readiness probes | **PASS** | Verified on live Deployment JSON specs for both `frontend` and `backend`; `backend` probes use `HTTP GET /health:3000`. |
| **Q1.B.7** | End-to-end UI, `/health`, `/api/books`, and `POST /api/orders` | **PASS** | `GET /` HTTP 200; `GET /health` -> `{"status":"ok","database":"connected"}`; `GET /api/books` -> 4 seeded books; `POST /api/orders` -> HTTP 201 with persisted `orderId`. |

### Question 2 â€” Monitoring, Dashboarding & Alerting (50 Marks)

| Check ID | Requirement | Status | Execution Evidence |
|---|---|---|---|
| **Q2.A.1** | Backend `/metrics` exposes HTTP request counts & process metrics | **PASS** | Verified `http_requests_total{method,route,status_code}`, `http_request_duration_seconds`, and `process_cpu_seconds_total` at `http://localhost:30080/metrics`. |
| **Q2.A.2** | Prometheus scrapes `bookstore` backend Service (`UP`) + cAdvisor + kube-state-metrics | **PASS** | All 5 active targets `UP`: `bookstore-backend` (2/2 endpoints), `kubernetes-cadvisor` (1/1), `kube-state-metrics` (1/1), `prometheus` (1/1). |
| **Q2.A.3** | Execute & verify all 3 required PromQL queries | **PASS** | Q1 (`sum(rate(http_requests_total[5m]))`) = live req/s (`1.04 req/s`); Q2 (`sum by (status_code) (http_requests_total)`) = `200`, `201`, `500` series; Q3 (`sum(rate(container_cpu_usage_seconds_total{namespace="bookstore", container!="", container!="POD"}[5m]))`) = `0.032 cores`. |
| **Q2.B.1** | Grafana connected to Prometheus datasource | **PASS** | `GET /api/health` -> `database=ok`; `GET /api/datasources/uid/prometheus/health` -> `status=OK`. |
| **Q2.B.2** | Grafana Dashboard **Online Bookstore Monitoring** with required panels | **PASS** | Provisioned & exported at `grafana/online-bookstore-dashboard.json` with 5 live panels (HTTP Request Rate, Requests by Status Code, Backend CPU Usage, Backend Pod Availability/Readiness, HTTP 5xx Error Rate %). |
| **Q2.C.1** | Grafana Alert Rule (>5% HTTP 5xx for 2m, min-traffic guard) & live firing test | **PASS** | Rule `Bookstore High HTTP 5xx Error Rate` (`for: 2m`, eval `30s`, guard `sum(rate(http_requests_total[5m])) > 0.01`, `noDataState: OK`) verified transitioning live `Normal` (0%) -> `Pending` (6.45%) -> `Alerting`/`firing` (26.12% after 2m) via controlled `/api/simulate-error` test. |

---

## 2. External Submission Items (User Action Only)

| Item | Status | Notes |
|---|---|---|
| **GitHub Fork & Pull Request to `atindeRR/SSED-ESE-Set-A`** | **PASS** | Forked to https://github.com/Mayankchaudhary2004/SSED-ESE-Set-A, pushed 3+ commits, and opened PR https://github.com/atindeRR/SSED-ESE-Set-A/pull/84 with Name (Mayank Chaudhary), Roll No (202401100300152), B.Tech CSE AI - C. |

---

## 3. Evidence Artifacts
- `EXAM_DELIVERABLES/QUESTION_1/evidence/q1-live-verification.txt`
- `EXAM_DELIVERABLES/QUESTION_2/evidence/q2-live-verification.txt`
- `EXAM_DELIVERABLES/QUESTION_2/evidence/q2-alert-firing-evidence.txt`
- `screenshots/01-bookstore-frontend.png`
- `screenshots/02-prometheus-targets.png`
- `screenshots/03-prometheus-promql-queries.png`
- `screenshots/04-grafana-dashboard.png`
- `screenshots/05-grafana-alert-rule.png`
