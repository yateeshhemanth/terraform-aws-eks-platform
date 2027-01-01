output "role_arn" {
  description = "ARN of the role GitHub Actions assumes. Put it in the workflow's role-to-assume."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the role GitHub Actions assumes."
  value       = aws_iam_role.this.name
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider, created or looked up."
  value       = local.provider_arn
}

output "allowed_subjects" {
  description = "Full sub values the trust policy accepts."
  value       = local.subjects
}
