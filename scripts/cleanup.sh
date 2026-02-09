#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

echo "Uninstalling Helm chart..."
helm uninstall todo-chatbot -n todo-app || true

echo "Deleting Kubernetes namespace: todo-app..."
kubectl delete namespace todo-app || true

echo "Stopping Minikube..."
minikube stop || true

echo "Deleting Minikube cluster..."
minikube delete || true

echo "Cleanup complete."
