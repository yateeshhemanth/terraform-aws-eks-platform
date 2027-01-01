output "lb_controller_role_arn" {
  description = "IRSA role used by the AWS Load Balancer Controller, or null if disabled."
  value       = var.enable_lb_controller ? aws_iam_role.lb_controller[0].arn : null
}

output "cluster_autoscaler_role_arn" {
  description = "IRSA role used by cluster-autoscaler, or null if disabled."
  value       = var.enable_cluster_autoscaler ? aws_iam_role.cluster_autoscaler[0].arn : null
}
