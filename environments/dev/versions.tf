terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # Partial backend config. Bucket and the rest come from backend.hcl:
  #   terraform init -backend-config=backend.hcl
  # Without that, init -backend=false works for validate and tests.
  backend "s3" {}
}
