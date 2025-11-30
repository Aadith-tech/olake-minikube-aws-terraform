#!/bin/bash

# Update and install dependencies
apt-get update -y
apt-get install -y apt-transport-https ca-certificates curl docker.io conntrack

systemctl enable docker
systemctl start docker
usermod -aG docker ubuntu

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl && mv kubectl /usr/local/bin/

# Install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
install minikube-linux-amd64 /usr/local/bin/minikube

# Install Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Start minikube with storage addon enabled
su - ubuntu -c "minikube start --cpus=3 --memory=6144 --driver=docker"

# Enable required addons
su - ubuntu -c "minikube addons enable ingress"
su - ubuntu -c "minikube addons enable default-storageclass"
su - ubuntu -c "minikube addons enable storage-provisioner"

# Wait for ingress controller to be ready
su - ubuntu -c "kubectl wait --for=condition=available --timeout=300s deployment/ingress-nginx-controller -n ingress-nginx"

# Copy kubeconfig for Terraform
su - ubuntu -c "kubectl config view --flatten --minify > /home/ubuntu/kubeconfig"

# This allows access via VM_PUBLIC_IP:8000
nohup su - ubuntu -c "kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 8000:80 --address=0.0.0.0" &

# Signal completion
touch /tmp/cloud-init-complete

