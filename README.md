# Documentation to Deploy OLake on Minikube with Terraform

This guide provides step-by-step instructions to deploy OLake on a Cloud Minikube cluster using Terraform. 

## Prerequisites

**Cloud Provider:** AWS

1. **AWS Account**
    - If you don't have one, create an AWS Management Console account: [https://aws.amazon.com/](https://aws.amazon.com/)

2. **IAM User with Permissions**
    - In the AWS Console, create an **IAM user** with programmatic access.
    - Assign necessary permissions for the user using managed policy or custom policy, e.g., **EC2**, **S3**.
    - Save the **AWS Access Key ID** and **AWS Secret Access Key** for this user.

3. **AWS CLI**
    - Install AWS CLI: [https://aws.amazon.com/cli/](https://aws.amazon.com/cli/)
    - Verify installation:
    ```bash
    aws --version
    ```
    - Configure CLI with your IAM credentials:
    ```bash
    aws configure
    ```

### Terraform Installation

Follow the official guide to download and install Terraform for your platform:  
[Terraform Installation Guide](https://developer.hashicorp.com/terraform/install)

**Terraform version used:** v1.13.3

**Verify the installation:**
```bash
  terraform -version
```

## Setup Instructions

### Terraform AWS and Helm Provider Setup

1. **Get the AWS and Helm Provider**  
   Visit the official Terraform AWS provider page to get the latest provider and configuration details:  
   [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

    Visit the official Terraform Helm provider page to get the latest provider and configuration details:   
    [Terraform Helm Provider](https://registry.terraform.io/providers/hashicorp/helm/latest/docs)
    

2. **Create a `main.tf` file**  
   In your project directory, create a file named `main.tf` and paste the following basic AWS provider and helm provider configuration. You can modify the `region` and `profile` as per your AWS setup. You can also keep provider and terraform blocks in separate files as per your project structure.

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.19.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "2.17.0"
    }
  }
}

provider "aws" {
  region  = "us-east-1"  # Change this to your preferred AWS region
  profile = "default"
}
```

3. **Initialize Terraform**  
   Run the following command in your project directory to initialize Terraform and download the AWS provider:
```bash
  terraform init
```

4. **Choose Backend for Terraform State**  
   Decide where you want to store your Terraform state file. You can use local storage or remote backends like AWS S3. For local storage, no additional configuration is needed. For S3 backend, add the following block to your `main.tf` or separate `backend.tf` file:
```hcl
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket-name"
    key    = "path/to/your/terraform.tfstate"
    region = "us-east-1" # Change this to your preferred AWS region
  }
}
```

5. **EC2 Instance Configuration**  
   Create a new file named `ec2_instance.tf` with required configuration to launch an EC2 instance for OLake deployment. Minimum VM specs: 4vCPU, 8GB RAM, 50GB storage and Ubuntu 22.04 LTS or later AMI.
```hcl
resource "aws_instance" "olake_vm" {
  ami                    = "ami-0abcdef1234567890" # Replace with the latest Ubuntu 22.04 LTS AMI ID for your region
  instance_type          = "c5.xlarge" # 4vCPU, 8GB RAM
  key_name               = "your-key-pair-name" # Replace with your EC2 key pair name
  vpc_security_group_ids = [aws_security_group.ec2_security_group.id]
  user_data              = file("Cloud-init.sh") # Script to setup OLake on the instance
  
  ebs_block_device {
    volume_size = 50 # 50GB storage
    volume_type = "gp3"
  }
  
  tags = {
    Name = "OLakeDeploymentInstance"
  }
}
```

6. **Setup Security Group**  
   Create a file named `security_group.tf` to define a security group that allows necessary inbound traffic for OLake deployment:
```hcl
resource "aws_security_group" "ec2_security_group" {
  name        = "ec2_security_group"
  description = "Allow SSH and OLake UI access"
  
  # Allow SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Allow OLake UI access on port 8000
  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name = "ec2_security_group"
  }
}
```

7. **Create Variables File (Optional)**  
   You can create a `variables.tf` file to manage your variables like region, instance type, etc. This is optional but recommended for better management. Sample is given below:
```hcl
variable "region" {
  description = "The AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "private_key_path" {
  description = "Path to the private key file for SSH access"
  type        = string
}
```

8. **Create Outputs File (Optional)**  
   You can create an `outputs.tf` file to output important information after deployment, such as the public IP of the EC2 instance:
```hcl
output "instance_public_ip" {
  description = "The public IP of the EC2 instance"
  value       = aws_instance.olake_vm.public_ip
}
```

9. **Create Cloud-init Script**  
   Create a file named `Cloud-init.sh` in the same directory with the following content to automate the installation of Docker, Minikube, kubectl, and OLake setup on the EC2 instance:
```bash
#!/bin/bash

# Update and install dependencies
apt-get update -y
apt-get install -y apt-transport-https ca-certificates curl docker.io conntrack

# Enable and start Docker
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

# Copy kubeconfig to home directory
su - ubuntu -c "cp ~/.kube/config ~/kubeconfig"
su - ubuntu -c "chmod 644 ~/kubeconfig"

# This allows access via VM_PUBLIC_IP:8000
nohup su - ubuntu -c "kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 8000:80 --address=0.0.0.0" &

# Signal completion
touch /tmp/cloud-init-complete
```

10. **Fetch Kubeconfig from EC2 Instance**  
    Create a file named `fetch_kubeconfig.tf` to automate fetching the kubeconfig from the EC2 instance and setting up local access to the Kubernetes cluster via SSH tunnel:

```hcl
resource "null_resource" "fetch_kubeconfig" {
  depends_on = [aws_instance.olake_vm]
  
  provisioner "local-exec" {
    command = <<-EOT
      IP=${aws_instance.olake_vm.public_ip}
      KEY=${var.private_key_path}
      TIMEOUT=300
      INTERVAL=5
      ELAPSED=0

      echo "Waiting for SSH on $IP..."
      until ssh -o StrictHostKeyChecking=no -i $KEY ubuntu@$IP "echo ok" >/dev/null 2>&1; do
        if [ $ELAPSED -ge $TIMEOUT ]; then
          echo "Timed out waiting for SSH" >&2
          exit 1
        fi
        sleep $INTERVAL
        ELAPSED=$((ELAPSED + INTERVAL))
      done

      echo "Waiting for cloud-init to complete..."
      ELAPSED=0
      until ssh -o StrictHostKeyChecking=no -i $KEY ubuntu@$IP "[ -f /tmp/cloud-init-complete ]" >/dev/null 2>&1; do
        if [ $ELAPSED -ge $TIMEOUT ]; then
          echo "Timed out waiting for cloud-init" >&2
          exit 1
        fi
        sleep $INTERVAL
        ELAPSED=$((ELAPSED + INTERVAL))
      done

      mkdir -p ~/.ssh ~/.kube
      ssh-keyscan -H $IP >> ~/.ssh/known_hosts 2>/dev/null

      scp -i $KEY ubuntu@$IP:/home/ubuntu/kubeconfig ~/.kube/config
      chmod 600 ~/.kube/config

      MINIKUBE_IP=$(grep 'server:' ~/.kube/config | awk '{print $2}' | sed 's|https://||' | cut -d: -f1)
      echo "Minikube IP: $MINIKUBE_IP"

      ssh -f -N -L 8443:$MINIKUBE_IP:8443 -i $KEY ubuntu@$IP
      sleep 5

      kubectl config set-cluster minikube --server=https://127.0.0.1:8443 --insecure-skip-tls-verify=true
      kubectl get nodes || echo "Warning: kubectl connection test failed"
    EOT
  }

  triggers = {
    instance_id = aws_instance.olake_vm.id
  }
}
```

**What this does:**
- Waits for SSH to be available on the EC2 instance
- Waits for cloud-init to complete (marked by `/tmp/cloud-init-complete` file)
- Copies the kubeconfig file from the EC2 instance to your local `~/.kube/config`
- Sets up an SSH tunnel from your local machine to the Minikube cluster running inside the EC2 instance
- Updates the kubeconfig to use `localhost:8443` (the tunnel endpoint)
- Tests the connection with `kubectl get nodes`

11. **Deploy OLake with Helm via Terraform**  
    Create a file named `helm_release.tf` to deploy OLake using Helm:

```hcl
resource "helm_release" "olake" {
  depends_on = [null_resource.fetch_kubeconfig]
  
  name       = "olake"
  repository = "https://datazip-inc.github.io/olake-helm"
  chart      = "olake"
  namespace  = "default"
  
  values = [
    file("${path.module}/values.yaml")
  ]
  
  timeout = 600
}
```

12. **Create values.yaml for OLake Configuration**  
    Create a `values.yaml` file in the project root to customize OLake deployment:

```yaml
# OLake Helm Chart Custom Values
olakeUI:
  service:
    type: ClusterIP 
    port: 80 
    targetPort: 8000

  ingress:
    enabled: true
    className: nginx
    annotations:
      nginx.ingress.kubernetes.io/ssl-redirect: "false"
    hosts:
      - host: ""
        paths:
          - path: /
            pathType: Prefix
    tls: []

# Add other custom values as needed
```

13. **Create Provider Configuration**  
    Create a file named `provider.tf` to configure Terraform providers:

```hcl

provider "aws" {
  region  = "us-east-1"  # Change this to your preferred AWS region
  profile = "default"
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}
```

### Deployment

1. **Configure Variables**  
   Create a `terraform.tfvars` file with your values:
   ```hcl
   region           = "us-east-1"
   private_key_path = "/path/to/your/private-key.pem"
   ```

2. **Initialize Terraform**
   ```bash
   terraform init
   ```

3. **Plan the Deployment**
   ```bash
   terraform plan
   ```

4. **Apply the Configuration**
   ```bash
   terraform apply
   ```

   Type `yes` when prompted to confirm.

5. **Wait for Deployment**  
   The deployment process will:
    - Create the EC2 instance
    - Run cloud-init to install Docker, Minikube, kubectl, and Helm
    - Start Minikube and enable required addons
    - Fetch kubeconfig and set up SSH tunnel
    - Deploy OLake using Helm

   This typically takes 5-10 minutes.

### Access OLake UI

Once deployment is complete, access the OLake UI:

1. **Get the Public IP**
   ```bash
   terraform output instance_public_ip
   ```

2. **Access the UI**  
   Open your browser and navigate to:
   ```
   http://<EC2_PUBLIC_IP>:8000
   ```

3. **Login Credentials**
    - **Username**: `admin`
    - **Password**: `password`

### Verify Deployment

Check the deployment status:

```bash
  # View all pods across all namespaces 
  kubectl get pods -A
```
```bash
  # Check OLake deployment status
  kubectl get pods -n default
```

## Troubleshooting

### Common Issues and Solutions

#### 1. SSH Tunnel Connection Failed
**Problem:** `kubectl` commands fail with "connection refused"

**Solution:**
```bash
# Check if SSH tunnel is running
ps aux | grep "ssh.*8443"

# If not running, manually create tunnel
PUBLIC_IP=$(terraform output -raw instance_public_ip)
MINIKUBE_IP=$(ssh -i /path/to/key.pem ubuntu@$PUBLIC_IP "grep 'server:' ~/.kube/config | awk '{print \$2}' | sed 's|https://||' | cut -d: -f1")

# Create tunnel
ssh -f -N -L 8443:$MINIKUBE_IP:8443 \
    -o StrictHostKeyChecking=no \
    -i /path/to/key.pem \
    ubuntu@$PUBLIC_IP

# Test connection
kubectl get nodes
```

#### 2. Cloud-init Timeout
**Problem:** Terraform times out waiting for cloud-init

**Solution:**
```bash
# SSH into the instance
ssh -i /path/to/key.pem ubuntu@<EC2_PUBLIC_IP>

# Check cloud-init status
sudo cloud-init status

# View cloud-init logs
sudo tail -f /var/log/cloud-init-output.log

# Check if Minikube started successfully
minikube status

# If Minikube failed, restart it
minikube delete
minikube start --cpus=3 --memory=6144 --driver=docker

# Enable addons
minikube addons enable ingress
minikube addons enable storage-provisioner
```

#### 3. Port 8000 Not Accessible
**Problem:** Cannot access OLake UI at `http://<EC2_IP>:8000`

**Solution:**
```bash
# Verify security group allows port 8000
aws ec2 describe-security-groups \
    --group-ids <SECURITY_GROUP_ID> \
    --query 'SecurityGroups[0].IpPermissions'

# Check port-forward is running on EC2
ssh -i /path/to/key.pem ubuntu@<EC2_PUBLIC_IP> \
    "ps aux | grep port-forward"

# If not running, restart port-forward
ssh -i /path/to/key.pem ubuntu@<EC2_PUBLIC_IP> \
    "nohup kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 8000:80 --address=0.0.0.0 > /tmp/port-forward.log 2>&1 &"
```

#### 4. Helm Release Failed
**Problem:** Helm deployment fails during `terraform apply`

**Solution:**
```bash
# Check Helm releases
helm list -A

# Check OLake pod status
kubectl get pods -n default

# View pod logs for errors
kubectl logs -n default <olake-pod-name>

# Check events
kubectl get events -n default --sort-by='.lastTimestamp'

# If needed, manually uninstall and reinstall
helm uninstall olake
helm repo add olake https://datazip-inc.github.io/olake-helm
helm repo update
helm install olake olake/olake -f values.yaml
```

#### 5. Kubeconfig Permission Issues
**Problem:** Cannot access `~/.kube/config`

**Solution:**
```bash
# Fix permissions
chmod 600 ~/.kube/config

# Verify kubeconfig is valid
kubectl config view

# Test connection
kubectl cluster-info
```

#### 6. Minikube API Server Not Accessible
**Problem:** Minikube shows "apiserver: Stopped"

**Solution:**
```bash
# SSH into EC2
ssh -i /path/to/key.pem ubuntu@<EC2_PUBLIC_IP>

# Check Docker containers
docker ps -a

# Restart Minikube
minikube delete
minikube start --cpus=3 --memory=6144 --driver=docker --apiserver-ips=<EC2_PRIVATE_IP>

# Wait for cluster to be ready
kubectl wait --for=condition=Ready nodes --all --timeout=300s
```

## Cleanup Instructions

To destroy all resources and avoid ongoing charges:

```bash
  terraform destroy
```

Type `yes` when prompted to confirm deletion of all resources.

**Important:** This will:
- Terminate the EC2 instance
- Delete all associated resources
- Remove the SSH tunnel