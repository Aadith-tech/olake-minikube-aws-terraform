variable "region" {
  type        = string
  default     = "ap-south-1"
  description = "The AWS region to deploy resources"
}
variable "ec2_config" {
    type = map(string)
        default = {
            ami_id = "ami-02b8269d5e85954ef"
            instance_type = "c5.xlarge"
          associate_public_ip_address = "true"
        }
    description = "EC2 instance configuration"
}

variable "ebs_config" {
  type = map(string)
    default = {
        device_name = "/dev/sda1"
        volume_type = "gp3"
        volume_size = "50"
       delete_on_termination = "true"
    }
  description = "EBS volume configuration"
}

variable "private_key_config" {
  type = map(string)
    default = {
        key_name = "aadithkey"
        private_key_path = "/Users/aaditharasu/downloads/aadithkey.pem"
    }
    description = "Private key configuration for SSH access"
}

variable "helm_config" {
    type = map(string)
        default = {
          release_name = "olake"
            chart_name = "olake"
            chart_repository = "https://datazip-inc.github.io/olake-helm"
            namespace = "default"
            timeout = "600"
          create_namespace = "true"
        }
        description = "Helm chart configuration"
}