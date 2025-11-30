
resource "aws_instance" "olake_vm" {
  associate_public_ip_address = var.ec2_config.associate_public_ip_address
  key_name = var.private_key_config.key_name
  ami = var.ec2_config.ami_id
  instance_type = var.ec2_config.instance_type
  user_data = file("Cloud-init.sh")
  security_groups = [aws_security_group.ec2_security_group.name]

  ebs_block_device {
    device_name = var.ebs_config.device_name
    volume_size = var.ebs_config.volume_size
    volume_type = var.ebs_config.volume_type
    delete_on_termination = var.ebs_config.delete_on_termination
  }

  tags = {
    Name = "olake_vm"
  }
}
