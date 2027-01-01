variable "cluster_name" {
  description = "Name of the EKS cluster Karpenter manages nodes for."
  type        = string
}

variable "cluster_endpoint" {
  description = "Kubernetes API endpoint of the cluster."
  type        = string
}

variable "region" {
  description = "AWS region of the cluster."
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the cluster's IAM OIDC provider (output of the eks module). Only used when controller_auth is irsa."
  type        = string
  default     = null
}

variable "oidc_issuer_url" {
  description = "OIDC issuer URL of the cluster (output of the eks module). Only used when controller_auth is irsa."
  type        = string
  default     = null
}

variable "controller_auth" {
  description = "How the Karpenter controller gets AWS credentials: irsa (OIDC trust on the service account) or pod_identity (EKS Pod Identity association)."
  type        = string
  default     = "irsa"

  validation {
    condition     = contains(["irsa", "pod_identity"], var.controller_auth)
    error_message = "controller_auth must be irsa or pod_identity."
  }

  validation {
    condition     = var.controller_auth != "irsa" || (var.oidc_provider_arn != null && var.oidc_issuer_url != null)
    error_message = "oidc_provider_arn and oidc_issuer_url are required when controller_auth is irsa."
  }
}

variable "namespace" {
  description = "Namespace for the Karpenter controller."
  type        = string
  default     = "kube-system"
}

variable "service_account_name" {
  description = "Service account used by the Karpenter controller."
  type        = string
  default     = "karpenter"
}

variable "chart_version" {
  description = "Version of the Karpenter Helm chart (oci://public.ecr.aws/karpenter/karpenter)."
  type        = string
  default     = "1.16.0"
}

variable "replicas" {
  description = "Number of controller replicas. Two is the usual choice so one can restart without pausing scaling."
  type        = number
  default     = 2
}

variable "node_role_name" {
  description = "Name of the IAM role for nodes launched by Karpenter. Defaults to <cluster_name>-karpenter-node."
  type        = string
  default     = null
}

variable "enable_spot" {
  description = "Create the EC2 Spot service-linked role. Needed before Karpenter can launch Spot instances in an account that has never used Spot."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags for IAM, SQS and EventBridge resources."
  type        = map(string)
  default     = {}
}
