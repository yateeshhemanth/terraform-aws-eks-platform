output "controller_role_arn" {
  description = "IAM role used by the Karpenter controller."
  value       = aws_iam_role.controller.arn
}

output "controller_auth" {
  description = "How the controller gets AWS credentials: irsa or pod_identity."
  value       = var.controller_auth
}

output "node_role_name" {
  description = "IAM role name for nodes launched by Karpenter. Use it in EC2NodeClass spec.role."
  value       = aws_iam_role.node.name
}

output "node_role_arn" {
  description = "IAM role ARN for nodes launched by Karpenter."
  value       = aws_iam_role.node.arn
}

output "node_instance_profile_name" {
  description = "Instance profile for the Karpenter node role, only needed if an EC2NodeClass sets spec.instanceProfile."
  value       = aws_iam_instance_profile.node.name
}

output "interruption_queue_name" {
  description = "SQS queue that receives interruption events."
  value       = aws_sqs_queue.interruption.name
}

output "interruption_queue_arn" {
  description = "ARN of the interruption queue."
  value       = aws_sqs_queue.interruption.arn
}
