resource "null_resource" "fetch_kubeconfig" {
  depends_on = [aws_instance.olake_vm]
  provisioner "local-exec" {
    command = <<-EOT
    IP=${aws_instance.olake_vm.public_ip}
    KEY=${var.private_key_config.private_key_path}
    TIMEOUT=300
    INTERVAL=5
    ELAPSED=0

    echo "Waiting for SSH on $IP"
    until ssh -o StrictHostKeyChecking=no -i $KEY ubuntu@$IP "echo ok" >/dev/null 2>&1; do
      if [ $ELAPSED -ge $TIMEOUT ]; then
        echo "Timed out waiting for SSH" >&2
        exit 1
      fi
      sleep $INTERVAL
      ELAPSED=$((ELAPSED + INTERVAL))
    done
    echo "SSH is available now"

    echo "Waiting for cloud-init to complete"
    ELAPSED=0
    until ssh -o StrictHostKeyChecking=no -i $KEY ubuntu@$IP "[ -f /tmp/cloud-init-complete ]" >/dev/null 2>&1; do
      if [ $ELAPSED -ge $TIMEOUT ]; then
        echo " Timed out waiting for cloud-init" >&2
        exit 1
      fi
      sleep $INTERVAL
      ELAPSED=$((ELAPSED + INTERVAL))
    done

    echo " Cloud-init is completed now"

    mkdir -p ~/.ssh ~/.kube
    ssh-keyscan -H $IP >> ~/.ssh/known_hosts 2>/dev/null

    echo "Copying kubeconfig from VM"
    scp -i $KEY ubuntu@$IP:/home/ubuntu/kubeconfig ~/.kube/config >/dev/null 2>&1
    chmod 600 ~/.kube/config

    # Extract Minikube IP from VM kubeconfig
    MINIKUBE_IP=$(ssh -i $KEY ubuntu@$IP "grep 'server:' /home/ubuntu/kubeconfig | awk '{print \$2}' | sed 's|https://||' | cut -d: -f1")
    echo "Minikube IP on VM: $MINIKUBE_IP"

    # Set up SSH tunnel to Minikube API
    echo "Setting up SSH tunnel to Minikube API..."
    ssh -f -N -L 8443:$MINIKUBE_IP:8443 -i $KEY ubuntu@$IP
    sleep 5

    echo "Updating kubeconfig to use local tunnel"
    kubectl config set-cluster minikube --server=https://127.0.0.1:8443 --insecure-skip-tls-verify=true

    echo "Testing to check Kubernetes connection working properly"
    kubectl get nodes || echo "kubectl connection test failed"
  EOT
  }

  triggers = {
    instance_id = aws_instance.olake_vm.id
  }
}

