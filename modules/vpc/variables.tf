variable "name" {
  description = "Name prefix for the VPC and its resources."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name. Used for the kubernetes.io/cluster/<name> subnet tag."
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR. Must be large enough for the public and private subnets (a /16 is comfortable)."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to spread subnets across."
  type        = number
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 4
    error_message = "az_count must be between 2 and 4. EKS needs subnets in at least two AZs."
  }
}

variable "availability_zones" {
  description = "AZ names to use, for example [\"ap-south-1a\", \"ap-south-1b\", \"ap-south-1c\"]. Empty picks the first az_count available AZs in the region. Pin these if the subnet layout must never change."
  type        = list(string)
  default     = []
}

variable "single_nat_gateway" {
  description = "Use one NAT gateway for all private subnets (cheaper) instead of one per AZ (survives an AZ failure)."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch Logs."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Retention for the flow logs log group."
  type        = number
  default     = 30
}

variable "karpenter_discovery" {
  description = "Tag private subnets with karpenter.sh/discovery=<cluster_name>, so an EC2NodeClass can select them by tag."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags for every resource."
  type        = map(string)
  default     = {}
}
