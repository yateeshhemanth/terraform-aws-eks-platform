variable "name" {
  description = "Name of the IAM role GitHub Actions assumes."
  type        = string
  default     = "github-actions-terraform-plan"
}

variable "github_repository" {
  description = "Repository allowed to assume the role, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "allowed_subjects" {
  description = "Subject suffixes allowed after repo:<owner>/<name>:. Use ref:refs/heads/main for pushes to main, pull_request for pull requests, or environment:<name> for a GitHub environment. Wildcards are not allowed, so a fork or another branch can't match by accident."
  type        = list(string)
  default     = ["ref:refs/heads/main", "pull_request"]

  validation {
    condition     = length(var.allowed_subjects) > 0 && alltrue([for s in var.allowed_subjects : !strcontains(s, "*") && s != ""])
    error_message = "allowed_subjects must have at least one entry and must not contain wildcards."
  }
}

variable "create_oidc_provider" {
  description = "Create the IAM OIDC provider for GitHub. Set false if the account already has one, since AWS allows only one per URL."
  type        = bool
  default     = true
}

variable "attach_read_only_policy" {
  description = "Attach the AWS managed ReadOnlyAccess policy, which is enough for terraform plan. Don't attach it to a role that applies."
  type        = bool
  default     = true
}

variable "state_bucket_arn" {
  description = "ARN of the S3 bucket holding Terraform state. When set, the role can read and write state and lock files in it. Leave null if state is local."
  type        = string
  default     = null
}

variable "max_session_duration" {
  description = "Maximum session length in seconds for the role."
  type        = number
  default     = 3600
}

variable "tags" {
  description = "Extra tags for IAM resources."
  type        = map(string)
  default     = {}
}
