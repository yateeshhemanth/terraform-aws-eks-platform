variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
}

variable "region" {
  description = "AWS region of the cluster. Passed to the controllers."
  type        = string
}

variable "vpc_id" {
  description = "VPC of the cluster. The load balancer controller needs it for subnet discovery."
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the cluster's IAM OIDC provider (output of the eks module)."
  type        = string
}

variable "oidc_issuer_url" {
  description = "OIDC issuer URL of the cluster (output of the eks module)."
  type        = string
}

variable "enable_lb_controller" {
  description = "Install the AWS Load Balancer Controller."
  type        = bool
  default     = true
}

variable "lb_controller_chart_version" {
  description = "Chart version of aws-load-balancer-controller."
  type        = string
  default     = "3.8.0"
}

variable "enable_cluster_autoscaler" {
  description = "Install cluster-autoscaler. Leave it off if you use Karpenter instead."
  type        = bool
  default     = true
}

variable "cluster_autoscaler_chart_version" {
  description = "Chart version of cluster-autoscaler."
  type        = string
  default     = "9.61.0"
}

variable "tags" {
  description = "Extra tags for IAM resources."
  type        = map(string)
  default     = {}
}
