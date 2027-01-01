locals {
  tags = merge(var.tags, { ManagedBy = "terraform" })
}

data "aws_partition" "current" {}

# Control plane

data "aws_caller_identity" "current" {}

resource "aws_kms_key" "secrets" {
  description             = "Encrypts Kubernetes secrets for ${var.cluster_name}"
  enable_key_rotation     = true
  deletion_window_in_days = 14

  # Same as the default key policy: the account keeps control of the key
  # through IAM.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "EnableIAMUserPermissions"
      Effect    = "Allow"
      Principal = { AWS = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action    = "kms:*"
      Resource  = "*"
    }]
  })

  tags = local.tags
}

resource "aws_kms_alias" "secrets" {
  name          = "alias/${var.cluster_name}-eks-secrets"
  target_key_id = aws_kms_key.secrets.key_id
}

# Created up front so retention is set. Otherwise EKS creates it on first log
# delivery with retention set to never expire.
resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.log_retention_days
  tags              = local.tags

  #checkov:skip=CKV_AWS_158:Encrypted with the CloudWatch Logs service key. A customer managed KMS key is on the TODO list.
  #checkov:skip=CKV_AWS_338:Control plane logs are kept for 30 days by default, which covers incident lookback for a dev cluster. Raise log_retention_days if you need longer.
}

resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-cluster"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "eks.amazonaws.com" }
    }]
  })
  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.endpoint_public_access ? var.public_access_cidrs : null
  }

  access_config {
    authentication_mode = var.authentication_mode
    # The IAM principal that creates the cluster becomes a cluster admin.
    # Turn this off once access entries for the admin roles are managed here.
    bootstrap_cluster_creator_admin_permissions = true
  }

  encryption_config {
    provider {
      key_arn = aws_kms_key.secrets.arn
    }
    resources = ["secrets"]
  }

  enabled_cluster_log_types = var.enabled_log_types

  tags = local.tags

  depends_on = [
    aws_iam_role_policy_attachment.cluster,
    aws_cloudwatch_log_group.cluster,
  ]

  #checkov:skip=CKV_AWS_39:The public endpoint is on by default so kubectl works from a laptop, and it can be turned off with endpoint_public_access. Private access is always enabled.
  #checkov:skip=CKV_AWS_38:public_access_cidrs defaults to 0.0.0.0/0 for first-time setup. Callers should pass their own office or VPN ranges.
}

# OIDC provider for IRSA

data "tls_certificate" "oidc" {
  url = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "this" {
  url             = aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.oidc.certificates[0].sha1_fingerprint]
  tags            = local.tags
}

locals {
  # Condition keys use the issuer host and path without the https:// prefix.
  oidc_issuer = replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
}

# Karpenter finds the security group for its nodes by this tag.
resource "aws_ec2_tag" "karpenter_discovery" {
  count = var.karpenter_discovery ? 1 : 0

  resource_id = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
  key         = "karpenter.sh/discovery"
  value       = var.cluster_name
}
