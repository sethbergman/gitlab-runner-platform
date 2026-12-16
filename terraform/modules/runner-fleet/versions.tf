terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 6.76"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.27, < 3.7"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.12, < 3.4"
    }
  }
}
