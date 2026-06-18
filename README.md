# Kubernetes Multi-Tier Application with Minikube and Helm

A practical multi-tier application deployed locally on Kubernetes using Minikube, Docker, Kubernetes manifests, NGINX Ingress, and Helm.

The project demonstrates how a frontend and backend application can be containerized, deployed as separate Kubernetes workloads, exposed through Services, routed through an Ingress controller, and managed as a reusable Helm release.

---

## Table of Contents

* [Project Overview](#project-overview)
* [Architecture](#architecture)
* [Features](#features)
* [Technology Stack](#technology-stack)
* [Project Structure](#project-structure)
* [Prerequisites](#prerequisites)
* [Application Components](#application-components)
* [Running the Project](#running-the-project)
* [Building Docker Images](#building-docker-images)
* [Loading Images into Minikube](#loading-images-into-minikube)
* [Deploying with Kubernetes Manifests](#deploying-with-kubernetes-manifests)
* [Enabling Ingress](#enabling-ingress)
* [Testing the Application](#testing-the-application)
* [Deploying with Helm](#deploying-with-helm)
* [Helm Upgrade and Rollback](#helm-upgrade-and-rollback)
* [Scaling](#scaling)
* [Self-Healing Test](#self-healing-test)
* [Monitoring and Troubleshooting](#monitoring-and-troubleshooting)
* [Common Issues](#common-issues)
* [Cleanup](#cleanup)
* [Key Lessons](#key-lessons)

---

## Project Overview

This project contains two application tiers:

* A frontend built with static HTML and served by NGINX
* A backend REST API built with Python Flask and served by Gunicorn

The frontend sends a request to the backend through the `/api` route.

Kubernetes manages the frontend and backend as separate Deployments with multiple replicas.

The application is exposed through an NGINX Ingress controller using path-based routing.

```text
/      → frontend service
/api   → backend service
```

The application can be deployed in two ways:

1. Using standard Kubernetes YAML manifests
2. Using a reusable Helm chart

---

## Architecture

```text
                         User / Browser
                               |
                               |
                               v
                     NGINX Ingress Controller
                         192.168.49.2
                               |
                 +-------------+-------------+
                 |                           |
                 |                           |
              Route: /                    Route: /api
                 |                           |
                 v                           v
       Frontend ClusterIP Service    Backend ClusterIP Service
                 |                           |
          +------+-------+             +-----+------+
          |              |             |            |
          v              v             v            v
    Frontend Pod 1  Frontend Pod 2  Backend Pod 1 Backend Pod 2
       NGINX           NGINX          Flask API     Flask API
```

### Request Flow

Frontend request:

```text
Browser
  ↓
Ingress /
  ↓
Frontend Service
  ↓
One of the frontend pods
```

Backend request:

```text
Browser
  ↓
Ingress /api
  ↓
Backend Service
  ↓
One of the backend pods
```

---

## Features

* Multi-tier frontend and backend architecture
* Dockerized frontend and backend
* Kubernetes Deployments
* Multiple application replicas
* ClusterIP and NodePort Services
* NGINX Ingress controller
* Path-based routing
* Liveness probes
* Readiness probes
* Kubernetes self-healing
* Horizontal manual scaling
* Helm chart packaging
* Helm upgrade and rollback
* Local Kubernetes environment with Minikube
* Service discovery inside Kubernetes
* Reliability testing with curl
* Basic Kubernetes monitoring and troubleshooting

---

## Technology Stack

### Application

* HTML
* JavaScript
* NGINX
* Python
* Flask
* Gunicorn

### Infrastructure

* Docker
* Kubernetes
* Minikube
* kubectl
* Helm
* NGINX Ingress Controller

---

## Project Structure

```text
minikube-multitier-app/
├── backend/
│   ├── app.py
│   ├── requirements.txt
│   └── Dockerfile
│
├── frontend/
│   ├── index.html
│   └── Dockerfile
│
├── k8s/
│   ├── backend-deployment.yml
│   ├── backend-service.yml
│   ├── frontend-deployment.yml
│   ├── frontend-service.yml
│   └── ingress.yml
│
├── multitier-chart/
│   ├── Chart.yaml
│   ├── values.yaml
│   ├── charts/
│   └── templates/
│       ├── _helpers.tpl
│       ├── backend-deployment.yaml
│       ├── backend-service.yaml
│       ├── frontend-deployment.yaml
│       ├── frontend-service.yaml
│       └── ingress.yaml
│
├── .gitignore
└── README.md
```

---

## Prerequisites

Install the following tools before running the project:

* Docker
* Minikube
* kubectl
* Helm
* curl

Check the installed versions:

```bash
docker --version
minikube version
kubectl version --client
helm version
curl --version
```

Your user should also have permission to access Docker without `sudo`.

Check:

```bash
groups
docker ps
```

The `docker` group should appear in the group list.

If it does not, add the current user:

```bash
sudo usermod -aG docker "$USER"
newgrp docker
```

---

## Application Components

## Backend

The backend is a small Flask API.

Main endpoints:

```text
GET /api
GET /health
```

Example `/api` response:

```json
{
  "message": "Hello from the Kubernetes backend API",
  "status": "success"
}
```

The `/health` endpoint is used by Kubernetes readiness and liveness probes.

Backend container port:

```text
5000
```

---

## Frontend

The frontend is a static HTML page served by NGINX.

It contains a button that sends a request to:

```javascript
fetch("/api")
```

Because the frontend and backend are exposed through the same Ingress address, the browser can call the backend without requiring a separate API hostname.

Frontend container port:

```text
80
```

---

# Running the Project

## 1. Clone the Repository

```bash
git clone YOUR_REPOSITORY_URL
cd minikube-multitier-app
```

---

## 2. Start Minikube

```bash
minikube start --driver=docker --cpus=2 --memory=4096
```

Check the cluster:

```bash
minikube status
```

Expected result:

```text
host: Running
kubelet: Running
apiserver: Running
kubeconfig: Configured
```

Check the node:

```bash
kubectl get nodes
```

Expected:

```text
minikube   Ready   control-plane
```

---

# Building Docker Images

Build the backend image:

```bash
docker build -t multitier-backend:v1 ./backend
```

Build the frontend image:

```bash
docker build -t multitier-frontend:v1 ./frontend
```

Confirm:

```bash
docker images | grep multitier
```

Expected images:

```text
multitier-backend    v1
multitier-frontend   v1
```

---

# Loading Images into Minikube

Since these images are built locally and are not pushed to Docker Hub, load them directly into Minikube.

```bash
minikube image load multitier-backend:v1
minikube image load multitier-frontend:v1
```

Verify:

```bash
minikube image ls | grep multitier
```

Expected:

```text
docker.io/library/multitier-backend:v1
docker.io/library/multitier-frontend:v1
```

The Kubernetes Deployments use:

```yaml
imagePullPolicy: Never
```

This tells Kubernetes to use the images already available inside Minikube.

---

# Deploying with Kubernetes Manifests

Apply all standard Kubernetes manifests:

```bash
kubectl apply -f k8s/
```

Check Deployments:

```bash
kubectl get deployments
```

Check Pods:

```bash
kubectl get pods
```

Check Services:

```bash
kubectl get services
```

Expected application resources:

```text
backend
frontend
backend-service
frontend-service
```

Expected pods:

```text
backend-xxxxx      1/1 Running
backend-xxxxx      1/1 Running
frontend-xxxxx     1/1 Running
frontend-xxxxx     1/1 Running
```

---

# Enabling Ingress

Enable the Minikube NGINX Ingress addon:

```bash
minikube addons enable ingress
```

Confirm:

```bash
minikube addons list | grep ingress
```

Expected:

```text
ingress   enabled
```

Check the Ingress controller:

```bash
kubectl get pods -n ingress-nginx
```

Expected:

```text
ingress-nginx-controller-xxxxx   1/1 Running
```

Apply the Ingress manifest:

```bash
kubectl apply -f k8s/ingress.yml
```

Check:

```bash
kubectl get ingress
```

Expected:

```text
multitier-ingress   nginx   *   192.168.49.2   80
```

Get the Minikube IP:

```bash
minikube ip
```

Typical result:

```text
192.168.49.2
```

---

# Testing the Application

## Test the Frontend

```bash
curl -i \
  --connect-timeout 3 \
  --max-time 10 \
  http://$(minikube ip)/
```

Expected:

```text
HTTP/1.1 200 OK
Content-Type: text/html
```

---

## Test the Backend

```bash
curl -i \
  --connect-timeout 3 \
  --max-time 10 \
  http://$(minikube ip)/api
```

Expected:

```text
HTTP/1.1 200 OK
Content-Type: application/json
```

Response:

```json
{
  "message": "Hello from the Kubernetes backend API",
  "status": "success"
}
```

---

## Open the Application in a Browser

```bash
xdg-open "http://$(minikube ip)"
```

Click:

```text
Call Backend API
```

The backend response should appear on the page.

---

## Test the Backend Inside the Cluster

Run a temporary curl pod:

```bash
kubectl run curl-test \
  --rm -it \
  --restart=Never \
  --image=curlimages/curl \
  -- curl http://backend-service:5000/api
```

This confirms that Kubernetes internal DNS and Service discovery are working.

---

# Deploying with Helm

The Helm chart is located in:

```text
multitier-chart/
```

## Validate the Chart

```bash
helm lint multitier-chart
```

Expected:

```text
1 chart(s) linted, 0 chart(s) failed
```

The following message is informational and does not indicate a failure:

```text
Chart.yaml: icon is recommended
```

---

## Render the Templates

```bash
helm template multitier-app ./multitier-chart
```

Save the generated manifests if required:

```bash
helm template multitier-app ./multitier-chart > rendered-manifests.yaml
```

Check the generated resource types:

```bash
grep "^kind:" rendered-manifests.yaml
```

Expected:

```text
kind: Service
kind: Service
kind: Deployment
kind: Deployment
kind: Ingress
```

---

## Run a Helm Dry Run

```bash
helm install multitier-app ./multitier-chart \
  --dry-run \
  --debug
```

If existing manually created resources conflict with the Helm release, remove them first:

```bash
kubectl delete -f k8s/
```

Helm does not automatically take ownership of resources created manually with kubectl.

---

## Install the Helm Chart

```bash
helm install multitier-app ./multitier-chart
```

Expected:

```text
NAME: multitier-app
STATUS: deployed
REVISION: 1
```

Check the release:

```bash
helm list
```

Check its status:

```bash
helm status multitier-app
```

Check all application resources:

```bash
kubectl get deployments,pods,services,ingress
```

Expected Helm-managed names:

```text
multitier-backend
multitier-frontend
multitier-ingress
```

---

## Confirm Helm Ownership

```bash
kubectl get ingress multitier-ingress \
  -o jsonpath='{.metadata.labels.app\.kubernetes\.io/managed-by}{"\n"}'
```

Expected:

```text
Helm
```

---

# Helm Upgrade and Rollback

## Upgrade the Backend Replica Count

Increase the backend replica count from 2 to 3:

```bash
helm upgrade multitier-app ./multitier-chart \
  --set backend.replicaCount=3
```

Verify:

```bash
kubectl get deployment multitier-backend
kubectl get pods -l app=multitier-backend
```

Expected:

```text
READY   3/3
```

Check release history:

```bash
helm history multitier-app
```

Expected:

```text
Revision 1   superseded   Install complete
Revision 2   deployed     Upgrade complete
```

---

## Roll Back the Release

Rollback to revision 1:

```bash
helm rollback multitier-app 1
```

Check rollout:

```bash
kubectl rollout status deployment/multitier-backend
```

Verify the replica count:

```bash
kubectl get deployment multitier-backend
```

The backend should return to 2 replicas.

Check the history:

```bash
helm history multitier-app
```

---

# Scaling

## Scale with kubectl

Scale the backend manually:

```bash
kubectl scale deployment multitier-backend --replicas=3
```

Check:

```bash
kubectl get deployment multitier-backend
kubectl get pods -l app=multitier-backend
```

Scale back:

```bash
kubectl scale deployment multitier-backend --replicas=2
```

When Helm manages the release, prefer changing the Helm values instead of relying only on manual scaling.

Example:

```bash
helm upgrade multitier-app ./multitier-chart \
  --set backend.replicaCount=3
```

---

# Self-Healing Test

List the backend pods:

```bash
kubectl get pods -l app=multitier-backend
```

Delete one pod:

```bash
kubectl delete pod BACKEND_POD_NAME
```

Check again:

```bash
kubectl get pods -l app=multitier-backend
```

Kubernetes automatically creates a replacement because the Deployment requires the configured number of replicas.

This demonstrates the Kubernetes reconciliation loop:

```text
Desired state: 2 backend pods
Actual state after deletion: 1 backend pod
Kubernetes action: creates 1 replacement pod
Final state: 2 backend pods
```

---

# Reliability Testing

Test the frontend 20 times:

```bash
for i in {1..20}; do
  printf "Frontend request %02d: " "$i"

  curl -sS \
    --connect-timeout 3 \
    --max-time 10 \
    -o /dev/null \
    -w "status=%{http_code} connect=%{time_connect}s total=%{time_total}s\n" \
    http://$(minikube ip)/

  sleep 1
done
```

Test the backend 20 times:

```bash
for i in {1..20}; do
  printf "Backend request %02d: " "$i"

  curl -sS \
    --connect-timeout 3 \
    --max-time 10 \
    -o /dev/null \
    -w "status=%{http_code} connect=%{time_connect}s total=%{time_total}s\n" \
    http://$(minikube ip)/api

  sleep 1
done
```

Healthy results should show:

```text
status=200
```

for every request.

---

# Monitoring and Troubleshooting

## Check All Resources

```bash
kubectl get all
```

Check application resources:

```bash
kubectl get deployments,pods,services,ingress
```

---

## Check Pod Details

```bash
kubectl describe pod POD_NAME
```

---

## Check Application Logs

Backend:

```bash
kubectl logs deployment/multitier-backend
```

Frontend:

```bash
kubectl logs deployment/multitier-frontend
```

---

## Check Ingress Logs

```bash
kubectl logs \
  -n ingress-nginx \
  deployment/ingress-nginx-controller \
  --tail=100
```

Follow logs live:

```bash
kubectl logs \
  -n ingress-nginx \
  deployment/ingress-nginx-controller \
  -f
```

---

## Check Service Endpoints

```bash
kubectl get endpointslices
```

Backend endpoints:

```bash
kubectl describe endpointslice \
  -l kubernetes.io/service-name=multitier-backend
```

Frontend endpoints:

```bash
kubectl describe endpointslice \
  -l kubernetes.io/service-name=multitier-frontend
```

---

## Check Node Health

```bash
kubectl describe node minikube
```

Check only conditions:

```bash
kubectl describe node minikube | grep -A10 Conditions
```

Healthy conditions should include:

```text
MemoryPressure   False
DiskPressure     False
PIDPressure      False
Ready            True
```

---

## Check Minikube Resource Usage

```bash
docker stats --no-stream minikube
```

---

## Enable Metrics Server

```bash
minikube addons enable metrics-server
```

Check the pod:

```bash
kubectl get pods -n kube-system | grep metrics-server
```

Check the Metrics API:

```bash
kubectl get apiservice v1beta1.metrics.k8s.io
```

When available:

```bash
kubectl top nodes
kubectl top pods -A
```

---

# Common Issues

## Docker Hub DNS Timeout

Example error:

```text
failed to fetch anonymous token
lookup auth.docker.io on 127.0.0.53:53: i/o timeout
```

Restart the Ubuntu DNS resolver:

```bash
sudo systemctl restart systemd-resolved
sudo resolvectl flush-caches
```

Restart Docker:

```bash
sudo systemctl restart docker
```

Test:

```bash
curl -I https://auth.docker.io
docker pull python:3.12-slim
```

---

## Docker Points to an Old Minikube Endpoint

Example:

```text
https://192.168.49.2:2376
no route to host
```

Reset Docker environment variables:

```bash
eval "$(minikube docker-env -u)"
```

Check:

```bash
echo "$DOCKER_HOST"
```

It should return nothing.

---

## Docker Permission Denied

Example:

```text
permission denied while trying to connect to the Docker API
```

Add the user to the Docker group:

```bash
sudo usermod -aG docker "$USER"
newgrp docker
```

Test:

```bash
docker ps
```

---

## Ingress Controller Stuck in ContainerCreating

Check:

```bash
kubectl describe pod \
  -n ingress-nginx \
  INGRESS_CONTROLLER_POD_NAME
```

Check events:

```bash
kubectl get events \
  -n ingress-nginx \
  --sort-by=.lastTimestamp
```

Manually pull the image:

```bash
minikube image pull \
  registry.k8s.io/ingress-nginx/controller:v1.14.3
```

Restart the controller:

```bash
kubectl rollout restart deployment ingress-nginx-controller \
  -n ingress-nginx
```

Check rollout:

```bash
kubectl rollout status deployment ingress-nginx-controller \
  -n ingress-nginx
```

---

## Helm Ownership Error

Example:

```text
resource exists and cannot be imported into the current release
invalid ownership metadata
```

This occurs when a resource was previously created manually with kubectl.

Remove the manually managed resources:

```bash
kubectl delete -f k8s/
```

Then install with Helm:

```bash
helm install multitier-app ./multitier-chart
```

---

## Metrics API Not Available

Example:

```text
error: Metrics API not available
```

Check the Metrics Server:

```bash
kubectl get pods -n kube-system | grep metrics-server
```

Check logs:

```bash
kubectl logs -n kube-system deployment/metrics-server
```

Check API registration:

```bash
kubectl get apiservice v1beta1.metrics.k8s.io
```

Wait until `AVAILABLE` becomes `True`.

---

## Curl Appears to Freeze

Always use connection and total timeouts:

```bash
curl -i \
  --connect-timeout 3 \
  --max-time 10 \
  http://$(minikube ip)/api
```

Restart the Ingress controller if necessary:

```bash
kubectl rollout restart deployment ingress-nginx-controller \
  -n ingress-nginx
```

---

## Browser Shows “Failed to Fetch”

Check:

```bash
curl -i http://$(minikube ip)/api
```

Check the browser Network tab.

Check Ingress logs:

```bash
kubectl logs \
  -n ingress-nginx \
  deployment/ingress-nginx-controller \
  --tail=100
```

The frontend uses:

```javascript
fetch("/api")
```

This is same-origin routing, so CORS configuration should not normally be required.

---

# Cleanup

## Uninstall the Helm Release

```bash
helm uninstall multitier-app
```

Check:

```bash
helm list
kubectl get deployments,pods,services,ingress
```

---

## Delete Manually Created Resources

```bash
kubectl delete -f k8s/
```

---

## Stop Minikube

```bash
minikube stop
```

This stops the cluster but preserves it.

Restart later with:

```bash
minikube start
```

---

## Delete Minikube

```bash
minikube delete
```

This completely removes the local cluster.

---

# Key Lessons

This project demonstrates several important Kubernetes and DevOps concepts.

### Containers

* Applications are packaged into Docker images.
* Frontend and backend are independently deployable.
* Local images can be loaded directly into Minikube.

### Deployments

* Deployments manage application replicas.
* Deployments maintain a desired state.
* Kubernetes automatically replaces failed or deleted pods.

### Services

* Services provide stable network identities.
* ClusterIP exposes applications internally.
* NodePort exposes applications through a node port.
* Service selectors connect Services to matching Pods.

### Ingress

* Ingress provides a single external entry point.
* Path-based routing directs traffic to different Services.
* `/` routes to the frontend.
* `/api` routes to the backend.

### Health Checks

* Readiness probes prevent traffic from reaching unready pods.
* Liveness probes restart unhealthy containers.

### Helm

* Helm packages Kubernetes resources into reusable charts.
* `values.yaml` separates configuration from templates.
* Helm releases support upgrades and rollbacks.
* Helm tracks resource ownership and revision history.

### Troubleshooting

* Pod events reveal scheduling, image, mount, and networking failures.
* Ingress logs show request routing and backend response times.
* EndpointSlices show the actual pods behind a Service.
* Resource conditions help identify memory, disk, and PID pressure.

---

# Author

Built as a practical Kubernetes, Minikube, Docker, Ingress, and Helm learning project.
