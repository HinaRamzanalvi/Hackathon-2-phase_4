# Phase IV: Todo AI Chatbot Kubernetes Deployment on Minikube

This document outlines the steps to deploy the full-stack Todo AI Chatbot application (Next.js frontend + FastAPI backend + MCP server + Neon DB) to a local Kubernetes cluster using Minikube and Helm.

## Current Architecture (Phase III Recap)
- **Frontend**: Next.js 16 with Better Auth and OpenAI ChatKit
- **Backend**: FastAPI with OpenAI Agents SDK and Official MCP SDK
- **Database**: Neon Serverless PostgreSQL (external, remains external)
- **Authentication**: Better Auth with JWT

## Phase IV Overview
This phase focuses on containerizing the application components and deploying them to Kubernetes, making the application scalable, robust, and easily manageable.

## Prerequisites

Before you begin, ensure you have the following installed:

1.  **Docker Desktop** (or Docker Engine): For building and managing Docker images.
    -   [Download Docker Desktop](https://www.docker.com/products/docker-desktop)
2.  **Minikube**: A local Kubernetes cluster.
    -   [Install Minikube](https://minikube.sigs.k8s.io/docs/start/)
3.  **kubectl**: The Kubernetes command-line tool.
    -   [Install kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl/)
4.  **Helm**: The Kubernetes package manager.
    -   [Install Helm](https://helm.sh/docs/intro/install/)
5.  **jq**: A lightweight and flexible command-line JSON processor. (Used in deploy scripts)
    -   [Install jq](https://stedolan.github.io/jq/download/)
6.  **Git Bash** (Windows users): For running the provided shell scripts.

## Environment Variable Setup

Create a `.env` file in the root directory of your project (e.g., `fullstacktodoapp/.env`) with the following variables. Replace the placeholder values with your actual secrets and configuration.

```ini
# .env file example
# Frontend Environment Variables
NEXT_PUBLIC_OPENAI_DOMAIN_KEY="your_openai_domain_key_for_frontend"
BETTER_AUTH_SECRET="your_better_auth_secret" # Used for JWT signing/verification

# Backend Environment Variables
DATABASE_URL="postgresql://user:password@host:port/database" # Your Neon DB connection string
OPENAI_API_KEY="your_openai_api_key_for_backend"
# BETTER_AUTH_SECRET is reused from above for backend JWT verification
# ALLOWED_ORIGINS will be dynamically set by Kubernetes Ingress or overridden in values-local.yaml
```

**Important**: For deploying secrets to Kubernetes, these values will be base64 encoded. The `deploy-local.sh` script handles this automatically from your `.env` file.

## Step-by-Step Deployment Instructions

Follow these steps to deploy the application to your local Minikube cluster:

### 1. Start Minikube

Open your terminal and run the setup script. This will start Minikube, enable necessary addons, and configure your Docker environment to use Minikube's Docker daemon.

```bash
cd phase4/scripts
./setup-minikube.sh
```

**Verify Minikube Status**:
```bash
minikube status
kubectl cluster-info
```

### 2. Build and Load Docker Images

The application images need to be built and loaded into the Minikube Docker daemon so that Kubernetes can find them.

```bash
cd phase4/scripts
./build-images.sh
```

### 3. Deploy to Minikube using Helm

This script will create the Kubernetes namespace, create secrets from your `.env` file, and deploy the application using the Helm chart.

```bash
cd phase4/scripts
./deploy-local.sh
```

**Note on Ingress Host**:
By default, the `deploy-local.sh` script attempts to determine the Ingress host based on your `values-local.yaml`.
- If `ingress.hosts[0].host` is set in `values-local.yaml` (e.g., `todo.minikube`), ensure you add an entry to your `/etc/hosts` file (or equivalent on Windows) mapping your Minikube IP to that hostname. You can get your Minikube IP with `minikube ip`.
  Example `/etc/hosts` entry: `192.168.49.2 todo.minikube` (replace `192.168.49.2` with your actual Minikube IP).
- If no specific host is set, the script will output instructions to access the application directly via the Minikube IP.

### 4. Verify Deployment

After deployment, check the status of your Kubernetes pods and services:

```bash
kubectl get pods -n todo-app
kubectl get svc -n todo-app
kubectl get ingress -n todo-app
```

You should see 2 frontend pods and 2 backend pods running, along with their respective services and the Ingress.

### 5. Access the Application

The `deploy-local.sh` script will output the URLs to access your frontend and backend API.

- **Frontend**: `http://<Minikube-IP>` or `http://<your-configured-ingress-host>`
- **Backend API**: `http://<Minikube-IP>/api` or `http://<your-configured-ingress-host>/api`

## Troubleshooting Common Issues

-   **Pods not starting/Crashing**:
    -   Check pod logs: `kubectl logs <pod-name> -n todo-app`
    -   Describe pod to see events: `kubectl describe pod <pod-name> -n todo-app`
-   **ImagePullBackOff**: Ensure Docker images were loaded into Minikube correctly (`./build-images.sh`).
-   **Service not reachable**:
    -   Verify service and endpoint status: `kubectl get svc,ep -n todo-app`
    -   Check Ingress rules: `kubectl get ingress -n todo-app -o yaml`
-   **Frontend/Backend API issues**: Check `NEXT_PUBLIC_API_URL` and `ALLOWED_ORIGINS` environment variables. Ensure CORS is correctly configured in the backend and Ingress.
-   **Secrets not found**: Verify the secret `todo-chatbot-app-secrets` exists and has the correct keys: `kubectl get secret todo-chatbot-app-secrets -n todo-app -o yaml`

## Cleanup Commands

To remove the deployed application and stop Minikube:

```bash
cd phase4/scripts
./cleanup.sh
```

## AI DevOps Integration (Examples)

Here are examples of how you might use `kubectl-ai` and `kagent` (if installed) for interacting with your Kubernetes cluster:

```bash
# Using kubectl-ai (assuming it's configured)
kubectl-ai "deploy the todo frontend with 2 replicas in todo-app namespace"
kubectl-ai "check if all pods are running in todo-app namespace"
kubectl-ai "show me the logs for backend pods in todo-app namespace"

# Using kagent (assuming it's configured)
kagent "analyze cluster health for todo-app"
kagent "check resource usage of todo deployments in todo-app namespace"
```

These tools can help you interact with your cluster using natural language queries, simplifying operations.
