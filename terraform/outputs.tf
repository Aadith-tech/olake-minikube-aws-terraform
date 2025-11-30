output "instance_id" {
  value = aws_instance.olake_vm.id
  description = "The ID of the EC2 instance"
}

output "instance_public_ip" {
  value       = aws_instance.olake_vm.public_ip
  description = "The public IP address of the EC2 instance"
}

output "instance_private_ip" {
    value       = aws_instance.olake_vm.private_ip
  description = "The private IP address of the EC2 instance"
}

output "instance_url" {
  value = "http://${aws_instance.olake_vm.public_ip}:8000"
  description = "The URL to access the application running on the EC2 instance"
}

output "instance_public_dns" {
  value       = aws_instance.olake_vm.public_dns
  description = "The public DNS of the EC2 instance"
}