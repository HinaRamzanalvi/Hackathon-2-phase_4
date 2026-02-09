#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

echo "Starting Minikube..."
minikube start --driver=docker --memory 4096 --cpus 4

echo "Enabling Ingress addon..."
minikube addons enable ingress

echo "Enabling metrics-server addon..."
minikube addons enable metrics-server

echo "Setting Docker environment for Minikube..."
eval $(minikube -p minikube docker-env)

echo "Minikube setup complete."
echo "You can now build and load images into Minikube's Docker daemon."
