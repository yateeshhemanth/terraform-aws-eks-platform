# Controller

resource "helm_release" "karpenter" {
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter"
  version    = var.chart_version
  namespace  = var.namespace

  # The chart installs its CRDs. NodePools and EC2NodeClasses are applied
  # afterwards with kubectl, see examples/karpenter/README.md.
  values = [yamlencode({
    replicas = var.replicas
    settings = {
      clusterName       = var.cluster_name
      clusterEndpoint   = var.cluster_endpoint
      interruptionQueue = aws_sqs_queue.interruption.name
    }
    serviceAccount = {
      name = var.service_account_name
      annotations = local.use_irsa ? {
        "eks.amazonaws.com/role-arn" = aws_iam_role.controller.arn
      } : {}
    }
    controller = {
      resources = {
        requests = { cpu = "200m", memory = "256Mi" }
        limits   = { memory = "1Gi" }
      }
    }
  })]

  depends_on = [
    aws_iam_role_policy_attachment.controller,
    aws_eks_access_entry.node,
    aws_eks_pod_identity_association.controller,
    aws_sqs_queue_policy.interruption,
  ]
}
