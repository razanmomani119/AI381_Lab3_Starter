# AI381 Lab 3 starter · a working Lab 2 service

Dr. Tariq Al-Omari · AI381 Machine Learning Operations · JUST · Fall 2026/27

Use this only if your own Lab 2 repository is not working. It is a complete Lab 2 solution for the churn
model: a FastAPI service with `/health` and `/predict`, tests, a multi-stage non-root Dockerfile and a
GitHub Actions workflow that tests, builds, scans and publishes the image to GHCR by commit SHA.
The full Lab 3 instructions, checkpoints and rubric are on e-learning. If you use this starter, say so in your video.

## Run it
```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
python -m src.train.train        # trains the model into models/
pytest -q                        # all tests should pass
uvicorn src.app.main:app --port 8000
curl -s localhost:8000/health
docker build -t churn-api:local . && docker run --rm -p 8000:8000 churn-api:local
```

## What Lab 3 adds (your work)
- MLflow in Docker Compose; log params, metrics, a data hash, the signature and the model
- Three candidate models compared per slice, latency and size; `MODEL_SELECTION.md`
- The `@champion` alias and a training workflow with a promotion gate
- Deploying the champion image: to Azure Container Apps with OIDC (optional), or on your own laptop with Docker Compose, with a smoke test either way
- Lineage: image tag → commit SHA → MLflow run ID

## Files that help you (read their comments first)
| File | What it is |
|---|---|
| `docker-compose.mlflow.yml` | The MLflow server. `docker compose -f docker-compose.mlflow.yml up -d --wait`, then open http://localhost:5000 |
| `src/train/train_mlflow.py` | Trains the candidates and logs every run. Your work is marked `TODO` |
| `scripts/promote.py` | The promotion gate. Exit code 1 means a model was blocked. Your thresholds are marked `TODO` |
| `.github/workflows/train.yml` | Runs the training and the gate on every pull request |
| `docker-compose.deploy.yml` and `scripts/smoke_test.sh` | The local deployment and the smoke test (works for Azure too) |
| `.github/workflows/deploy-azure.yml.example` | The Azure option, switched off until you rename it |
| `MODEL_SELECTION.md` | The template for your decision |

Requirements note: `requirements-dev.txt` adds `mlflow`. Run `pip install -r requirements-dev.txt` again after you update the starter.

The data files (`data/churn_v1.csv`, `data/churn_v2.csv`) are the same as in the Lab 1 starter kit.

## Local Deployment Verification

The API was deployed successfully using Docker Compose.

- Health endpoint: GET /health
- Prediction endpoint: POST /predict
- Model: Logistic Regression
- Model version: 1
- AUC: 0.798
- F1 Score: 0.495
- P95 Latency: 4.85 ms

---

## Lab 5: Production Deployment, Observability, GitOps & Data Drift

### 1. Overall Architecture

```text
GitHub (branch: lab5)
  ├── CI/CD (.github/workflows/ci.yml)
  │     └── Ruff -> Train -> Pytest -> Docker Build -> Smoke Test -> Trivy -> GHCR Push -> Update deploy/app.yaml
  └── Argo CD (namespace: argocd, app: churn-api, path: deploy/, manual sync)
        ├── Deployment, Service, HPA (1..5), HTTPRoute  --> namespace: default
        ├── GatewayClass (eg), Gateway (churn-gateway)    --> Envoy Gateway (http://127.0.0.1)
        └── ServiceMonitor, PrometheusRule (churn-api-slo) --> namespace: monitoring (kube-prometheus-stack)
```

### 2. Running the API

**Local (venv):**
```powershell
.\.venv\Scripts\python.exe -m uvicorn src.app.main:app --port 8000
Invoke-RestMethod http://127.0.0.1:8000/health
Invoke-RestMethod http://127.0.0.1:8000/metrics
```

**Docker:**
```powershell
docker build -t churn-api:local .
docker run --rm -p 8000:8000 churn-api:local
```

### 3. Deploying to Kubernetes (Minikube) & Envoy Gateway

Manifests live in `deploy/`:
- `deploy/app.yaml`: `Deployment` (`churn-api`, non-root UID 10001, `readOnlyRootFilesystem: true`, liveness/readiness probes on `/health`, CPU/memory requests & limits), `Service` (`8000` HTTP, `8001` metrics -> targetPort `8000`), `HorizontalPodAutoscaler` (`minReplicas: 1`, `maxReplicas: 5`, CPU target `60%`), and `HTTPRoute` (`churn-api`).
- `deploy/gateway.yaml`: `GatewayClass` (`eg`) and `Gateway` (`churn-gateway` on port 80).
- `deploy/monitoring.yaml`: `ServiceMonitor` (`churn-api` scraping `/metrics` every `15s`).
- `deploy/slo.yaml`: `PrometheusRule` (`churn-api-slo`) defining alert `ChurnAPIHighErrorRate` (non-2xx rate > 1% for 5m).

To expose the `LoadBalancer` Gateway on `http://127.0.0.1` in Minikube, keep `minikube tunnel` running in an elevated/separate terminal:
```powershell
minikube tunnel
```
Then verify the API through the Gateway:
```powershell
Invoke-RestMethod http://127.0.0.1/health
Invoke-RestMethod http://127.0.0.1/predict -Method Post -ContentType "application/json" -InFile sample_request.json
```

### 4. Monitoring, Grafana & SLO Alerting

Prometheus and Grafana are installed via `kube-prometheus-stack` using `monitoring/values.yaml` (with `serviceMonitorSelectorNilUsesHelmValues: false` and `ruleSelectorNilUsesHelmValues: false`).

- **Application metrics** exposed on `/metrics`:
  - `http_requests_total` (labels: `path`, `status`)
  - `http_request_duration_seconds` (histogram, label: `path`)
  - `churn_prediction_probability` (histogram)
- **Grafana dashboard** (`AI381 Monitoring Dashboard`, 4 panels: Requests per Second, P95 Latency, Error Rate, Prediction Distribution):
  - Exported in `AI381-Monitoring-Dashboard.json`.
  - Persisted for Kubernetes sidecar provisioning in `monitoring/dashboard-configmap.yaml`:
    ```powershell
    kubectl apply -f monitoring/dashboard-configmap.yaml
    kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
    ```
- **Prometheus & SLO rule inspection**:
  ```powershell
  kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
  # Inspect /targets and /rules (churn-api-slo / ChurnAPIHighErrorRate)
  ```

### 5. Load Testing (Locust) & HPA Verification

`locustfile.py` sends `POST /predict` requests with `wait_time = between(0.1, 0.3)`.

Run a load test against the Gateway:
```powershell
.\.venv\Scripts\locust.exe -f locustfile.py --headless -u 30 -r 5 -t 60s --host http://127.0.0.1
kubectl get hpa churn-api -w
```

Recorded 30-user benchmark results (HPA scaled `churn-api` from 1 to 5 replicas):
- Concurrent users: `30`
- Total requests: `581` (`0` failures)
- Average response time: `596.89 ms`
- Median: `320 ms`
- P95: `3900 ms`
- P99: `6889 ms`

### 6. Data Drift Detection (Evidently 0.7.23)

Generate the shifted dataset and HTML drift report:
```powershell
.\.venv\Scripts\python.exe make_shifted_data.py
.\.venv\Scripts\python.exe drift_report.py
```
- Reference dataset: `data/churn_v1.csv`
- Shifted dataset: `data/churn_shifted.csv` (derived from `data/churn_v2.csv`, with `monthly_fee` renamed to `monthly_charges` in `drift_report.py`)
- Output report: `drift_report.html`
- Recorded drift result: dataset drift score `0.6` (drift detected in 3 of 5 features: `monthly_charges`, `tenure_months`, `support_calls`; no drift in `contract`, `internet_service`).

### 7. CI/CD & Argo CD GitOps

- **CI/CD (`.github/workflows/ci.yml`)**: On push/PR to `lab5` (or `workflow_dispatch`), runs `ruff check .`, `python -m src.train.train`, `pytest -q tests`, builds the Docker image with `GIT_SHA`, runs `/health` and `/predict` smoke tests, scans for `CRITICAL` vulnerabilities with Trivy, pushes `ghcr.io/razanmomani119/ai381_lab3_starter:<short_sha>` to GHCR, and commits the updated `image:` in `deploy/app.yaml`.
- **Argo CD (`churn-api` in `argocd`)**: Tracks branch `lab5`, path `deploy`. Manual sync is preserved (`Prune=false`, `Delete=false`), so after CI updates `deploy/app.yaml`, trigger a manual sync in the Argo CD UI or CLI (`argocd app sync churn-api`) and verify:
  ```powershell
  kubectl get application churn-api -n argocd
  kubectl get deploy,pods,hpa -n default
  ```

### 8. Cost Estimation & Infrastructure

- `COST.md` provides an illustrative monthly AKS estimate (`2 x Standard_D2as_v5`, ~$151.84/month compute-only).
- `infra/main.tf` provisions **Azure Container Apps** (not AKS), with `budget_amount = 10` defined in `infra/variables.tf` for the optional commented-out budget alert resource.
