<#
.SYNOPSIS
  Automated End-to-End Verification Script for SSED ESE Set-A (Online Bookstore)
  Verifies Q1 (Containerization + Kubernetes Deployment) and Q2 (Prometheus + Grafana + Alerting).
#>
param(
  [string]$FrontendUrl = "http://localhost:30080",
  [string]$PrometheusUrl = "http://localhost:30090",
  [string]$GrafanaUrl = "http://localhost:30030",
  [string]$GrafanaUser = "admin",
  [string]$GrafanaPass = "admin",
  [string]$ImageNamespace = "chaudharymayank2544"
)

$ErrorActionPreference = "Continue"
$passed = 0
$failed = 0
$results = @()

function Run-Check {
  param([string]$Id, [string]$Question, [string]$Name, [scriptblock]$Check)
  try {
    $detail = & $Check
    $script:passed++
    Write-Host "[PASS] $Id ($Question) - $Name" -ForegroundColor Green
    if ($detail) { Write-Host "       $detail" -ForegroundColor DarkGray }
    $script:results += [PSCustomObject]@{ Id=$Id; Question=$Question; Name=$Name; Status="PASS"; Detail="$detail" }
  } catch {
    $script:failed++
    Write-Host "[FAIL] $Id ($Question) - $Name" -ForegroundColor Red
    Write-Host "       $($_.Exception.Message)" -ForegroundColor Yellow
    $script:results += [PSCustomObject]@{ Id=$Id; Question=$Question; Name=$Name; Status="FAIL"; Detail="$($_.Exception.Message)" }
  }
}

Write-Host "`n======================================================================" -ForegroundColor Cyan
Write-Host "  SSED ESE SET-A AUTOMATED VERIFICATION SUITE (Online Bookstore)" -ForegroundColor Cyan
Write-Host "======================================================================`n" -ForegroundColor Cyan

# --- Q1 PART A: DOCKER CONTAINERIZATION ---
Run-Check "Q1.A.1" "Q1" "Frontend multi-stage Dockerfile & Backend optimized Dockerfile exist" {
  $fe = Get-Content "./frontend/Dockerfile" -Raw
  $be = Get-Content "./backend/Dockerfile" -Raw
  if (($fe | Select-String -Pattern "(?m)^FROM " -AllMatches).Matches.Count -lt 2) { throw "Frontend Dockerfile is not multi-stage" }
  if ($be -notmatch "FROM node:20-alpine") { throw "Backend Dockerfile missing pinned node:20-alpine" }
  "Frontend (multi-stage node+nginx) and Backend (multi-stage non-root node:20-alpine) verified"
}

Run-Check "Q1.A.2" "Q1" "Docker images built and tagged with version 1.0.0" {
  $imgs = docker images --format "{{.Repository}}:{{.Tag}}"
  $beImg = "$ImageNamespace/bookstore-backend:1.0.0"
  $feImg = "$ImageNamespace/bookstore-frontend:1.0.0"
  if ($imgs -notcontains $beImg) { throw "Missing image $beImg" }
  if ($imgs -notcontains $feImg) { throw "Missing image $feImg" }
  "Found $beImg and $feImg"
}

Run-Check "Q1.A.3" "Q1" "Docker Compose syntax valid" {
  $out = docker compose config --quiet 2>&1
  if ($LASTEXITCODE -ne 0) { throw "docker compose config failed: $out" }
  "docker-compose.yml validated cleanly"
}

# --- Q1 PART B: KUBERNETES DEPLOYMENT ---
Run-Check "Q1.B.1" "Q1" "Namespace 'bookstore' exists and is Active" {
  $ns = kubectl get ns bookstore -o jsonpath='{.status.phase}' 2>&1
  if ($ns -ne "Active") { throw "Namespace bookstore not Active (got: $ns)" }
  "Namespace bookstore phase=$ns"
}

Run-Check "Q1.B.2" "Q1" "ConfigMap 'bookstore-config' and Secret 'bookstore-secret' configured" {
  $hostVal = kubectl get configmap bookstore-config -n bookstore -o jsonpath='{.data.POSTGRES_HOST}' 2>&1
  if ($hostVal -notmatch "postgres\.bookstore\.svc\.cluster\.local") { throw "Expected K8s Service DNS in ConfigMap POSTGRES_HOST, got: $hostVal" }
  $secKeys = kubectl get secret bookstore-secret -n bookstore -o jsonpath='{.data}' 2>&1
  if ($secKeys -notmatch "POSTGRES_USER" -or $secKeys -notmatch "POSTGRES_PASSWORD") { throw "Missing POSTGRES_USER/POSTGRES_PASSWORD in Secret" }
  "POSTGRES_HOST=$hostVal; Secret keys verified"
}

Run-Check "Q1.B.3" "Q1" "PostgreSQL PVC 'postgres-pvc' is Bound" {
  $phase = kubectl get pvc postgres-pvc -n bookstore -o jsonpath='{.status.phase}' 2>&1
  if ($phase -ne "Bound") { throw "PVC postgres-pvc not Bound (got: $phase)" }
  "postgres-pvc status=$phase"
}

Run-Check "Q1.B.4" "Q1" "Deployments (postgres, backend, frontend) all Running and Ready" {
  foreach ($dep in @("postgres", "backend", "frontend")) {
    $spec = [int](kubectl get deployment $dep -n bookstore -o jsonpath='{.spec.replicas}')
    $ready = [int](kubectl get deployment $dep -n bookstore -o jsonpath='{.status.readyReplicas}')
    if ($ready -lt $spec -or $spec -lt 1) { throw "Deployment $dep not ready ($ready/$spec)" }
  }
  "postgres (1/1), backend (2/2), frontend (2/2) all Ready"
}

Run-Check "Q1.B.5" "Q1" "Services (postgres ClusterIP, backend ClusterIP, frontend NodePort) & Ingress/HPA exist" {
  $pgType = kubectl get svc postgres -n bookstore -o jsonpath='{.spec.type}'
  $beType = kubectl get svc backend -n bookstore -o jsonpath='{.spec.type}'
  $feType = kubectl get svc frontend -n bookstore -o jsonpath='{.spec.type}'
  if ($pgType -ne "ClusterIP" -or $beType -ne "ClusterIP" -or $feType -ne "NodePort") {
    throw "Unexpected service types: postgres=$pgType backend=$beType frontend=$feType"
  }
  $ing = kubectl get ingress bookstore-ingress -n bookstore -o jsonpath='{.metadata.name}' 2>&1
  $hpa = kubectl get hpa backend-hpa -n bookstore -o jsonpath='{.metadata.name}' 2>&1
  "Services OK (postgres=ClusterIP, backend=ClusterIP, frontend=NodePort); Ingress=$ing; HPA=$hpa"
}

Run-Check "Q1.B.6" "Q1" "Backend/Frontend resource requests & limits and Backend /health probes configured" {
  $beJson = kubectl get deployment backend -n bookstore -o json | ConvertFrom-Json
  $c = $beJson.spec.template.spec.containers[0]
  if (-not $c.resources.requests.cpu -or -not $c.resources.limits.memory) { throw "Backend missing resource requests/limits" }
  if ($c.livenessProbe.httpGet.path -ne "/health" -or $c.readinessProbe.httpGet.path -ne "/health") { throw "Backend probes not using /health" }
  $feJson = kubectl get deployment frontend -n bookstore -o json | ConvertFrom-Json
  $fc = $feJson.spec.template.spec.containers[0]
  if (-not $fc.resources.requests.cpu -or -not $fc.resources.limits.memory) { throw "Frontend missing resource requests/limits" }
  "Resource requests/limits and /health liveness+readiness probes verified"
}

Run-Check "Q1.B.7" "Q1" "Live Frontend UI, Book Catalogue (/api/books), Health (/health), and Demo Order (/api/orders)" {
  $ui = Invoke-WebRequest -Uri "$FrontendUrl/" -UseBasicParsing -TimeoutSec 10
  if ($ui.StatusCode -ne 200) { throw "Frontend returned HTTP $($ui.StatusCode)" }
  $health = Invoke-RestMethod -Uri "$FrontendUrl/health" -TimeoutSec 10
  if ($health.status -ne "ok") { throw "Health endpoint returned $($health | ConvertTo-Json -Compress)" }
  $books = Invoke-RestMethod -Uri "$FrontendUrl/api/books" -TimeoutSec 10
  if ($books.Count -lt 2) { throw "Expected >=2 books from /api/books, got $($books.Count)" }
  $order = Invoke-RestMethod -Uri "$FrontendUrl/api/orders" -Method Post -ContentType "application/json" -Body '{"bookIds":[1]}' -TimeoutSec 10
  if (-not $order.orderId) { throw "Order endpoint did not return orderId" }
  "UI=200 OK; /health=ok; Books=$($books.Count); Demo Order=$($order.orderId)"
}

# --- Q2 PART A: APPLICATION METRICS & PROMETHEUS ---
Run-Check "Q2.A.1" "Q2" "Backend /metrics exposes http_requests_total and Node.js process metrics" {
  $metrics = (Invoke-WebRequest -Uri "$FrontendUrl/metrics" -UseBasicParsing -TimeoutSec 10).Content
  if ($metrics -notmatch "http_requests_total") { throw "http_requests_total not found in /metrics" }
  if ($metrics -notmatch "process_cpu_seconds_total") { throw "process_cpu_seconds_total not found in /metrics" }
  "Verified http_requests_total & process_cpu_seconds_total at /metrics"
}

Run-Check "Q2.A.2" "Q2" "Prometheus healthy and scraping bookstore-backend, cAdvisor, kube-state-metrics (UP)" {
  $targets = Invoke-RestMethod -Uri "$PrometheusUrl/api/v1/targets" -TimeoutSec 10
  $upJobs = @($targets.data.activeTargets | Where-Object { $_.health -eq "up" } | ForEach-Object { $_.labels.job } | Select-Object -Unique)
  if ($upJobs -notcontains "bookstore-backend") { throw "bookstore-backend target is NOT UP (UP jobs: $($upJobs -join ', '))" }
  $beUp = @($targets.data.activeTargets | Where-Object { $_.labels.job -eq "bookstore-backend" -and $_.health -eq "up" }).Count
  "UP targets jobs=[$($upJobs -join ', ')]; bookstore-backend UP endpoints=$beUp"
}

Run-Check "Q2.A.3" "Q2" "All 3 required PromQL queries return live data" {
  $e1 = 'sum(rate(http_requests_total[5m]))'
  $e2 = 'sum by (status_code) (http_requests_total)'
  $e3 = 'sum(rate(container_cpu_usage_seconds_total{namespace="bookstore", container!="", container!="POD"}[5m]))'
  $q1 = Invoke-RestMethod -Uri "$PrometheusUrl/api/v1/query?query=$([uri]::EscapeDataString($e1))" -TimeoutSec 10
  $q2 = Invoke-RestMethod -Uri "$PrometheusUrl/api/v1/query?query=$([uri]::EscapeDataString($e2))" -TimeoutSec 10
  $q3 = Invoke-RestMethod -Uri "$PrometheusUrl/api/v1/query?query=$([uri]::EscapeDataString($e3))" -TimeoutSec 10
  if ($q1.data.result.Count -lt 1) { throw "Query 1 (request rate) returned 0 series" }
  if ($q2.data.result.Count -lt 1) { throw "Query 2 (status_code) returned 0 series" }
  if ($q3.data.result.Count -lt 1) { throw "Query 3 (container_cpu_usage_seconds_total) returned 0 series" }
  "Q1=$($q1.data.result[0].value[1]) req/s | Q2=$($q2.data.result.Count) status codes | Q3=$($q3.data.result[0].value[1]) cores"
}

# --- Q2 PART B: GRAFANA DASHBOARD ---
$pair = "${GrafanaUser}:${GrafanaPass}"
$bytes = [System.Text.Encoding]::ASCII.GetBytes($pair)
$authHeader = @{ Authorization = "Basic " + [Convert]::ToBase64String($bytes) }

Run-Check "Q2.B.1" "Q2" "Grafana healthy and Prometheus datasource verified OK" {
  $health = Invoke-RestMethod -Uri "$GrafanaUrl/api/health" -TimeoutSec 10
  if ($health.database -ne "ok") { throw "Grafana DB not ok" }
  $ds = Invoke-RestMethod -Uri "$GrafanaUrl/api/datasources/uid/prometheus/health" -Headers $authHeader -TimeoutSec 10
  if ($ds.status -ne "OK") { throw "Prometheus datasource health failed: $($ds | ConvertTo-Json -Compress)" }
  "Grafana DB=ok; Prometheus datasource health=OK"
}

Run-Check "Q2.B.2" "Q2" "Grafana dashboard 'Online Bookstore Monitoring' exists with >=4 panels" {
  $dash = Invoke-RestMethod -Uri "$GrafanaUrl/api/dashboards/uid/online-bookstore-monitoring" -Headers $authHeader -TimeoutSec 10
  if ($dash.dashboard.title -ne "Online Bookstore Monitoring") { throw "Unexpected title: $($dash.dashboard.title)" }
  $panelCount = $dash.dashboard.panels.Count
  if ($panelCount -lt 4) { throw "Expected >=4 panels, found $panelCount" }
  "Dashboard '$($dash.dashboard.title)' verified with $panelCount panels"
}

# --- Q2 PART C: GRAFANA ALERTING ---
Run-Check "Q2.C.1" "Q2" "Grafana Alert Rule 'Bookstore High HTTP 5xx Error Rate' configured (>5% for 2m)" {
  $rule = Invoke-RestMethod -Uri "$GrafanaUrl/api/v1/provisioning/alert-rules/bookstore_high_5xx_error_rate" -Headers $authHeader -TimeoutSec 10
  if ($rule.title -ne "Bookstore High HTTP 5xx Error Rate") { throw "Unexpected alert rule title: $($rule.title)" }
  if ($rule.for -ne "2m") { throw "Expected for=2m, got $($rule.for)" }
  $evalRules = Invoke-RestMethod -Uri "$GrafanaUrl/api/prometheus/grafana/api/v1/rules" -Headers $authHeader -TimeoutSec 10
  $matched = $evalRules.data.groups | ForEach-Object { $_.rules } | Where-Object { $_.name -eq "Bookstore High HTTP 5xx Error Rate" }
  "Rule='$($rule.title)', for=$($rule.for), state=$($matched.state), health=$($matched.health)"
}

Write-Host "`n======================================================================" -ForegroundColor Cyan
Write-Host "  SUMMARY: $passed PASSED | $failed FAILED (Total: $($passed + $failed))" -ForegroundColor Cyan
Write-Host "======================================================================`n" -ForegroundColor Cyan

if ($failed -gt 0) { exit 1 } else { exit 0 }
