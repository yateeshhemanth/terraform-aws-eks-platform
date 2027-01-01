output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "nat_gateway_public_ips" {
  description = "Egress IPs of the NAT gateways."
  value       = module.vpc.nat_gateway_public_ips
}

output "update_kubeconfig" {
  description = "Command to configure kubectl for this cluster."
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}

output "karpenter_node_role_name" {
  description = "Node role name to put in the EC2NodeClass."
  value       = module.karpenter.node_role_name
}

output "karpenter_interruption_queue" {
  description = "SQS queue Karpenter reads interruption events from."
  value       = module.karpenter.interruption_queue_name
}
