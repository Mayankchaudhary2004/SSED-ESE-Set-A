# Online Bookstore — Deployment & Monitoring Guide (SSED ESE Set-A)

| Student Details | Information |
|---|---|
| **Name** | Mayank Chaudhary |
| **University Roll Number** | 202401100300152 |
| **Program** | B.Tech |
| **Branch** | CSE AI - C |
| **Course** | Software System Engineering and DevOps (`AI316B`) — ESE Set A |

> The original examination question paper is preserved unmodified in [README.md](./README.md). This guide documents the completed deployment, URLs, Docker Hub images, monitoring setup, and verification commands.

## 1. Published Container Images (Docker Hub)
- **Backend:** `chaudharymayank2544/bookstore-backend:1.0.0` — https://hub.docker.com/r/chaudharymayank2544/bookstore-backend
- **Frontend:** `chaudharymayank2544/bookstore-frontend:1.0.0` — https://hub.docker.com/r/chaudharymayank2544/bookstore-frontend

## 2. Live Service URLs (Local `kind` Cluster)
| Component | Namespace | Service Type | URL |
|---|---|---|---|
| **Online Bookstore UI** | `bookstore` | `NodePort` (`30080`) | http://localhost:30080 |
| **Bookstore API** | `bookstore` | `ClusterIP` (`3000`, proxied via Frontend) | http://localhost:30080/api/books |
| **Backend Health** | `bookstore` | `ClusterIP` (`3000`, proxied via Frontend) | http://localhost:30080/health |
| **Backend Metrics** | `bookstore` | `ClusterIP` (`3000`, proxied via Frontend) | http://localhost:30080/metrics |
| **Prometheus UI** | `monitoring` | `NodePort` (`30090`) | http://localhost:30090 |
| **Grafana UI** | `monitoring` | `NodePort` (`30030`) | http://localhost:30030 (`admin` / `admin`) |

## 3. Quick Start (Reproduce Entire Exam Solution)
```powershell
# 1. Create local Kubernetes cluster with NodePort mappings
kind create cluster --config ./kind-config.yaml

# 2. Deploy Online Bookstore (Q1)
kubectl apply -f ./k8s/
kubectl get pods,svc,pvc,cm,secret,ingress,hpa -n bookstore

# 3. Deploy Prometheus, kube-state-metrics, and Grafana (Q2)
kubectl apply -f ./k8s/monitoring/
kubectl get pods,svc -n monitoring

# 4. Run full automated verification (16 checks covering Q1 & Q2)
powershell -ExecutionPolicy Bypass -File ./verify-set-a.ps1
```

## 4. Key Deliverables in This Repository
- **Application & Docker:** `backend/Dockerfile`, `frontend/Dockerfile`, `frontend/nginx.conf`, `docker-compose.yml`
- **Kubernetes Manifests (Q1):** `k8s/00-namespace.yaml` through `k8s/08-hpa.yaml`, `kind-config.yaml`
- **Monitoring & Alerting (Q2):** `prometheus/prometheus.yml`, `k8s/monitoring/`, `grafana/online-bookstore-dashboard.json`, `grafana/alert-rules.yaml`
- **Screenshots:** `screenshots/`
- **Organized Deliverables & Reports:** `EXAM_DELIVERABLES/` (`MASTER_SUMMARY.md`, `VERIFICATION_REPORT.md`, `EXECUTION_COMMANDS.md`, `FINAL_EXAM_REVISION.md`, `QUESTION_1/`, `QUESTION_2/`)
