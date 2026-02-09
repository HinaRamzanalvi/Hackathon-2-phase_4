# Deployment Architecture and Considerations

This document details the deployment architecture for the Todo AI Chatbot application on Kubernetes, focusing on Minikube for local development and testing.

## 1. Architecture Diagram (Conceptual)

```
+-------------------+       +-------------------+       +-------------------+
|     User Client   |       |    Internet/      |       |                   |
| (Browser/Mobile)  |<----->|  Minikube Ingress |<----->|   Kubernetes      |
+-------------------+       | (Nginx Controller)|       |    Cluster        |
                            +-------------------+       | (Minikube)        |
                                                        |                   |
                                                        | +---------------+ |
                                                        | | Frontend      | |
                                                        | | (Next.js)     | |
                                                        | | Replicas (x2) | |
                                                        | +-----^---+-----+ |
                                                        |       |   |       |
                                                        |       |   v       |
                                                        | +-----v---+-----+ |
                                                        | | Backend       | |
                                                        | | (FastAPI)     | |
                                                        | | Replicas (x2) | |
                                                        | +-------+-------+ |
                                                        |         |         |
                                                        |         v         |
                                                        | +---------------+ |
                                                        | |  External     | |
                                                        | |  Neon DB      | |
                                                        | +---------------+ |
                                                        |                   |
                                                        +-------------------+
```

### Components:

-   **User Client**: Interacts with the frontend via web browser.
-   **Minikube Ingress (Nginx Controller)**: Acts as the entry point to the cluster. It routes external traffic to the correct internal services based on paths and hosts. It also handles CORS policies for local development.
-   **Kubernetes Cluster (Minikube)**: The local environment orchestrating the application.
-   **Frontend Deployment (Next.js)**: Two replicas of the Next.js application, serving the user interface.
-   **Backend Deployment (FastAPI)**: Two replicas of the FastAPI application, providing the API and integrating with OpenAI agents and MCP SDK.
-   **External Neon DB**: The PostgreSQL database hosted on Neon, external to the Kubernetes cluster.

## 2. Service Communication Flow

1.  **Client to Frontend**: The user's browser sends requests to the Minikube Ingress (e.g., `http://todo.minikube/`). The Ingress routes these requests to the `frontend-service`.
2.  **Client to Backend API**: API calls from the frontend (or directly from the client, if needed) to `http://todo.minikube/api/*` are routed by the Ingress to the `backend-service`.
3.  **Frontend to Backend (Internal)**: The frontend, when running within the cluster, communicates with the backend via its internal Kubernetes service name (e.g., `http://backend-service.todo-app.svc.cluster.local`). However, due to the Ingress configuration, all traffic including API calls from the frontend will go through the Ingress, leveraging its routing and CORS capabilities. The `NEXT_PUBLIC_API_URL` environment variable is set to the Ingress path.
4.  **Backend to External Neon DB**: The FastAPI backend connects directly to the Neon Serverless PostgreSQL database using the `DATABASE_URL` secret. This connection is external to the Kubernetes cluster.
5.  **Backend to OpenAI/MCP SDKs**: The backend makes outbound requests to OpenAI and MCP services. These are external integrations.

## 3. Database Connectivity (External Neon)

-   The Neon Serverless PostgreSQL database remains an external, managed service.
-   The Kubernetes cluster does **not** host the database.
-   The `DATABASE_URL` (connection string) for Neon is stored as a Kubernetes Secret (`todo-chatbot-app-secrets`) and injected into the backend deployment as an environment variable.
-   The backend application uses this environment variable to establish a direct connection to the Neon database.
-   **Security Note**: Ensure your Neon project's network access settings allow connections from your Minikube host's IP address if any restrictions are in place.

## 4. Scaling Instructions

The application is configured with two replicas for both frontend and backend deployments by default, providing basic high availability and load distribution.

### To Scale Deployments:

You can adjust the `replicaCount.frontend` and `replicaCount.backend` values in `phase4/helm/todo-chatbot/values.yaml` or `phase4/helm/todo-chatbot/values-local.yaml`.

**Example using `helm upgrade` to scale backend to 3 replicas:**

```bash
helm upgrade --install todo-chatbot phase4/helm/todo-chatbot 
  --namespace todo-app 
  -f phase4/helm/todo-chatbot/values.yaml 
  -f phase4/helm/todo-chatbot/values-local.yaml 
  --set replicaCount.backend=3
```

Alternatively, you can directly use `kubectl scale` for temporary scaling:

```bash
kubectl scale deployment/todo-chatbot-backend --replicas=3 -n todo-app
kubectl scale deployment/todo-chatbot-frontend --replicas=1 -n todo-app
```

For automatic scaling, you would typically configure Horizontal Pod Autoscalers (HPAs) based on CPU or memory utilization. This setup is beyond the scope of this local Minikube deployment but can be easily added to the Helm chart.

## 5. Health Checks and Readiness Probes

Both frontend and backend deployments are configured with:

-   **Liveness Probes**: To determine if a container is still running. If the liveness probe fails, Kubernetes will restart the container.
    -   Frontend: `GET /api/health`
    -   Backend: `GET /health`
-   **Readiness Probes**: To determine if a container is ready to serve requests. If the readiness probe fails, the endpoint controller removes the Pod's IP address from the endpoints of all Services that match the Pod.
    -   Frontend: `GET /api/health`
    -   Backend: `GET /health`

These probes ensure that only healthy and ready pods receive traffic, improving the overall reliability of the application. The paths `/api/health` for the frontend and `/health` for the backend are assumptions and should be implemented in your respective applications.

## 6. Resource Limits

Resource limits are set in the deployment configurations to ensure that the applications run stably within the Minikube environment.

-   **Frontend**:
    -   Limits: 256Mi memory, 100m CPU
    -   Requests: 128Mi memory, 50m CPU
-   **Backend**:
    -   Limits: 512Mi memory, 200m CPU
    -   Requests: 256Mi memory, 100m CPU

These values are configured in `values.yaml` and can be adjusted as needed. Ensure your Minikube instance has sufficient resources (`minikube start --memory X --cpus Y`) to accommodate these limits.
