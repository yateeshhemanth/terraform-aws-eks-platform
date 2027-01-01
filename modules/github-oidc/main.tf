locals {
  tags     = merge(var.tags, { ManagedBy = "terraform" })
  oidc_url = "token.actions.githubusercontent.com"

  subjects = [for s in var.allowed_subjects : "repo:${var.github_repository}:${s}"]

  provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

data "aws_partition" "current" {}

# GitHub's OIDC issuer. IAM checks the token signature against its own trust
# store for this issuer, but the provider still wants a thumbprint, so read
# the current one from the certificate chain instead of hardcoding it.
data "tls_certificate" "github" {
  url = "https://${local.oidc_url}"
}

resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url             = "https://${local.oidc_url}"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.github.certificates[length(data.tls_certificate.github.certificates) - 1].sha1_fingerprint]
  tags            = local.tags
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1

  url = "https://${local.oidc_url}"
}

resource "aws_iam_role" "this" {
  name                 = var.name
  max_session_duration = var.max_session_duration

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = local.provider_arn }
      Condition = {
        StringEquals = {
          "${local.oidc_url}:aud" = "sts.amazonaws.com"
          # Exact subjects only, for example
          # repo:owner/name:ref:refs/heads/main
          "${local.oidc_url}:sub" = local.subjects
        }
      }
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "read_only" {
  count = var.attach_read_only_policy ? 1 : 0

  role       = aws_iam_role.this.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/ReadOnlyAccess"
}

# Plan needs to read the state and take the S3 lock, which writes and deletes
# the .tflock object.
resource "aws_iam_role_policy" "state" {
  count = var.state_bucket_arn != null ? 1 : 0

  name = "terraform-state"
  role = aws_iam_role.this.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = var.state_bucket_arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${var.state_bucket_arn}/*"
      },
    ]
  })
}
