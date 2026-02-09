#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

echo "Setting Docker environment to Minikube's Docker daemon..."
eval $(minikube -p minikube docker-env)

echo "Building frontend Docker image..."
docker build -t todo-frontend:latest -f phase4/docker/frontend.Dockerfile .

echo "Building backend Docker image..."
docker build -t todo-backend:latest -f phase4/docker/backend.Dockerfile .

echo "Docker images built and loaded into Minikube."
