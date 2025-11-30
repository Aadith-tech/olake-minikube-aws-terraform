provider "aws" {
  region = var.region
  profile = "iamadmin-general"
}

provider "helm" {
  kubernetes {
    config_path = pathexpand("~/.kube/config")
  }
}

