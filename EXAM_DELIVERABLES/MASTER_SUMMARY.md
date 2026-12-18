# SSED ESE Set-A — Master Summary

| Field | Details |
|---|---|
| **Student Name** | Mayank Chaudhary |
| **University Roll Number** | 202401100300152 |
| **Program & Branch** | B.Tech — CSE AI - C |
| **Course** | Software System Engineering and DevOps (`AI316B`) |
| **Examination** | End Semester Examination — **Set A** (100 Marks: Q1 50 Marks + Q2 50 Marks) |
| **Application** | Online Bookstore (React/Vite + Nginx, Node.js/Express + `prom-client`, PostgreSQL 16) |
| **Source Repository** | https://github.com/atindeRR/SSED-ESE-Set-A |
| **Overall Status** | **PASS (16/16 automated verification checks + live alert firing verified)** |

---

## 1. Completed Questions Overview

| Question | Scope | Key Technologies | Status |
|---|---|---|---|
| **Q1 (50 Marks)** | Containerization (Part A) & Kubernetes Deployment (Part B) | Docker multi-stage builds, Docker Hub, Nginx reverse proxy, `kind` Kubernetes, Namespace `bookstore`, ConfigMap, Secret, PVC, Deployments, Services (ClusterIP/NodePort), Ingress, HPA | **PASS** |
| **Q2 (50 Marks)** | Application Metrics, Prometheus, Grafana Dashboard & 5xx Alerting | `prom-client` `/metrics`, Prometheus v2.54.1 (K8s endpoints SD, cAdvisor, kube-state-metrics), 3 PromQL queries, Grafana v11.2.0 dashboard **Online Bookstore Monitoring** (5 panels), Grafana Unified Alerting (`>5%` HTTP 5xx for `2m` with minimum-traffic guard) | **PASS** |

---

## 2. Published Docker Hub Artifacts

| Service | Image Tag | Size | Registry Link |
|---|---|---|---|
| **Backend API** | `chaudharymayank2544/bookstore-backend:1.0.0` | 219 MB | https://hub.docker.com/r/chaudharymayank2544/bookstore-backend |
| **Frontend UI** | `chaudharymayank2544/bookstore-frontend:1.0.0` | 73.8 MB | https://hub.docker.com/r/chaudharymayank2544/bookstore-frontend |

---

## 3. Running Services & Endpoints

| Service | Namespace | Access Type | URL |
|---|---|---|---|
| **Online Bookstore UI** | `bookstore` | NodePort `30080` | `http://localhost:30080` |
| **Backend Health** | `bookstore` | ClusterIP `3000` (proxied) | `http://localhost:30080/health` |
| **Book Catalogue API** | `bookstore` | ClusterIP `3000` (proxied) | `http://localhost:30080/api/books` |
| **Demo Orders API** | `bookstore` | ClusterIP `3000` (proxied) | `http://localhost:30080/api/orders` |
| **Backend Metrics** | `bookstore` | ClusterIP `3000` (proxied) | `http://localhost:30080/metrics` |
| **Prometheus UI & API** | `monitoring` | NodePort `30090` | `http://localhost:30090` |
| **Grafana UI** | `monitoring` | NodePort `30030` | `http://localhost:30030` (`admin` / `admin`) |

---

## 4. Repository & Deliverables Structure

- **Original Submission Locations (Preserved & Populated):**
  - `backend/Dockerfile`, `backend/.dockerignore`, `backend/src/server.js`
  - `frontend/Dockerfile`, `frontend/.dockerignore`, `frontend/nginx.conf`, `frontend/src/main.jsx`, `frontend/vite.config.js`
  - `docker-compose.yml`, `kind-config.yaml`, `.gitignore`, `DEPLOYMENT_GUIDE.md`
  - `k8s/00-namespace.yaml` ... `k8s/08-hpa.yaml`
  - `prometheus/prometheus.yml`, `prometheus/prometheus.compose.yml`
  - `k8s/monitoring/00-monitoring-namespace.yaml` ... `k8s/monitoring/03a-grafana-dashboard-cm.yaml`
  - `grafana/online-bookstore-dashboard.json`, `grafana/alert-rules.yaml`
  - `screenshots/01-bookstore-frontend.png` ... `screenshots/05-grafana-alert-rule.png`
  - `verify-set-a.ps1` (16-check automated verification script)
- **Organized Supplementary Deliverables (`EXAM_DELIVERABLES/`):**
  - `EXAM_DELIVERABLES/QUESTION_1/` (Dockerfiles, K8s manifests, live evidence, README)
  - `EXAM_DELIVERABLES/QUESTION_2/` (Prometheus config, Grafana dashboard & alerts, K8s monitoring manifests, live evidence, README)
  - `EXAM_DELIVERABLES/MASTER_SUMMARY.md`
  - `EXAM_DELIVERABLES/EXECUTION_COMMANDS.md`
  - `EXAM_DELIVERABLES/VERIFICATION_REPORT.md`
  - `EXAM_DELIVERABLES/FINAL_EXAM_REVISION.md`
