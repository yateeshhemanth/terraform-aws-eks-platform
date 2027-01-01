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

  # Remote state in S3. Create the bucket first, fill in the name, then run
  # terraform init -migrate-state. Locking uses the S3 lock file, so no
  # DynamoDB table is needed (Terraform 1.10+).
  #
  # backend "s3" {
  #   bucket       = "REPLACE-ME-tfstate-bucket"
  #   key          = "eks-platform/dev/terraform.tfstate"
  #   region       = "ap-south-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}
