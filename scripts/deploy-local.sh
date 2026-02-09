#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

# Load environment variables from .env file
if [ -f .env ]; then
    export $(cat .env | xargs)
else
    echo ".env file not found. Please create one with your secrets."
    exit 1
fi

echo "Building and loading Docker images into Minikube..."
./phase4/scripts/build-images.sh

echo "Creating Kubernetes namespace: todo-app..."
kubectl create namespace todo-app || true

echo "Creating secrets from .env file..."
# Ensure secrets are base64 encoded
BETTER_AUTH_SECRET_B64=$(echo -n "$BETTER_AUTH_SECRET" | base64)
OPENAI_API_KEY_B64=$(echo -n "$OPENAI_API_KEY" | base64)
DATABASE_URL_B64=$(echo -n "$DATABASE_URL" | base64)

# Apply secrets
kubectl apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: todo-chatbot-app-secrets # Must match the name used in Helm templates: <Release Name>-app-secrets
  namespace: todo-app
type: Opaque
data:
  BETTER_AUTH_SECRET: "$BETTER_AUTH_SECRET_B64"
  OPENAI_API_KEY: "$OPENAI_API_KEY_B64"
  DATABASE_URL: "$DATABASE_URL_B64"
EOF

echo "Deploying with Helm..."
helm upgrade --install todo-chatbot phase4/helm/todo-chatbot \
  --namespace todo-app \
  -f phase4/helm/todo-chatbot/values.yaml \
  -f phase4/helm/todo-chatbot/values-local.yaml \
  # If you want to dynamically set the ingress host, uncomment the line below
  # --set "ingress.hosts[0].host=$(minikube ip).nip.io"

echo "Deployment complete. Waiting for pods to be ready (this may take a few minutes)..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/instance=todo-chatbot -n todo-app --timeout=300s

INGRESS_HOST=$(helm get values todo-chatbot -n todo-app -o json | jq -r '.ingress.hosts[0].host')
if [ -z "$INGRESS_HOST" ] || [ "$INGRESS_HOST" == "chart-example.local" ]; then
    echo "Ingress host not explicitly set in Helm values. Using Minikube IP."
    INGRESS_HOST=$(minikube ip)
    echo "You might need to add an entry to your /etc/hosts file to access by hostname."
    echo "Example: $INGRESS_HOST todo.minikube"
else
    echo "Ingress configured with host: $INGRESS_HOST"
fi


echo "Accessing the application:"
echo "Frontend: http://$INGRESS_HOST"
echo "Backend API: http://$INGRESS_HOST/api"
echo "If using a custom hostname like 'todo.minikube', ensure it's added to your /etc/hosts file mapping to Minikube IP (e.g., $(minikube ip) todo.minikube)."
