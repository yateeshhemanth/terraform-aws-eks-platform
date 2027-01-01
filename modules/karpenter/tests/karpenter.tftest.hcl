# Plan-only tests with mocked providers. Nothing is created, no cluster is
# contacted and no credentials are needed.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition  = "aws"
      dns_suffix = "amazonaws.com"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111122223333"
    }
  }
}

mock_provider "helm" {}

# The node role and queue ARNs are only known after apply, and the controller
# policy refers to them, so give them placeholder values during plan.
override_resource {
  target          = aws_iam_role.node
  override_during = plan
  values = {
    arn = "arn:aws:iam::111122223333:role/platform-dev-karpenter-node"
  }
}

override_resource {
  target          = aws_sqs_queue.interruption
  override_during = plan
  values = {
    arn = "arn:aws:sqs:ap-south-1:111122223333:platform-dev"
  }
}

variables {
  cluster_name      = "platform-dev"
  cluster_endpoint  = "https://EXAMPLE.gr7.ap-south-1.eks.amazonaws.com"
  region            = "ap-south-1"
  oidc_provider_arn = "arn:aws:iam::111122223333:oidc-provider/oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
  oidc_issuer_url   = "https://oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
}

run "irsa_by_default" {
  command = plan

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.controller.assume_role_policy).Statement :
      s.Action == "sts:AssumeRoleWithWebIdentity" &&
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:sub"], "") == "system:serviceaccount:kube-system:karpenter" &&
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:aud"], "") == "sts.amazonaws.com"
    ])
    error_message = "With IRSA the controller role must trust only the karpenter service account and check the audience."
  }

  assert {
    condition     = jsondecode(aws_iam_role.controller.assume_role_policy).Statement[0].Principal.Federated == var.oidc_provider_arn
    error_message = "With IRSA the controller role must trust the cluster's OIDC provider."
  }

  assert {
    condition     = length(aws_eks_pod_identity_association.controller) == 0
    error_message = "No Pod Identity association should be created when using IRSA."
  }
}

run "pod_identity" {
  command = plan

  variables {
    controller_auth   = "pod_identity"
    oidc_provider_arn = null
    oidc_issuer_url   = null
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.controller.assume_role_policy).Statement :
      s.Principal.Service == "pods.eks.amazonaws.com" && contains(s.Action, "sts:AssumeRole") && contains(s.Action, "sts:TagSession")
    ])
    error_message = "With Pod Identity the controller role must trust pods.eks.amazonaws.com for AssumeRole and TagSession."
  }

  assert {
    condition     = length(aws_eks_pod_identity_association.controller) == 1 && aws_eks_pod_identity_association.controller[0].service_account == "karpenter"
    error_message = "With Pod Identity the karpenter service account needs an association."
  }
}

run "node_role_and_access_entry" {
  command = plan

  assert {
    condition     = jsondecode(aws_iam_role.node.assume_role_policy).Statement[0].Principal.Service == "ec2.amazonaws.com"
    error_message = "The node role must be assumable by EC2."
  }

  assert {
    condition     = !contains([for a in aws_iam_role_policy_attachment.node : a.policy_arn], "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy")
    error_message = "The Karpenter node role should not carry AmazonEKS_CNI_Policy; the CNI uses IRSA."
  }

  assert {
    condition     = aws_eks_access_entry.node.type == "EC2_LINUX"
    error_message = "Karpenter nodes need an EC2_LINUX access entry to join the cluster."
  }

  assert {
    condition     = aws_iam_instance_profile.node.role == aws_iam_role.node.name
    error_message = "The instance profile should use the Karpenter node role."
  }

  assert {
    condition     = output.node_role_name == "platform-dev-karpenter-node"
    error_message = "The node role name should default to <cluster>-karpenter-node."
  }
}

run "controller_can_only_pass_its_node_role" {
  command = plan

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_policy.controller.policy).Statement :
      s.Sid == "AllowPassingInstanceRole" && s.Resource == aws_iam_role.node.arn
    ])
    error_message = "The controller should only be able to pass the Karpenter node role."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_policy.controller.policy).Statement :
      s.Sid == "AllowScopedDeletion" && try(s.Condition.StringEquals["aws:ResourceTag/kubernetes.io/cluster/platform-dev"], "") == "owned"
    ])
    error_message = "The controller should only terminate instances tagged for this cluster."
  }
}

run "interruption_queue_gets_events" {
  command = plan

  assert {
    condition     = length(aws_cloudwatch_event_rule.interruption) == 5 && length(aws_cloudwatch_event_target.interruption) == 5
    error_message = "Expected five EventBridge rules sending to the interruption queue."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.interruption["spot_interruption"].event_pattern)["detail-type"][0] == "EC2 Spot Instance Interruption Warning"
    error_message = "The spot interruption rule has the wrong event pattern."
  }

  assert {
    condition     = alltrue([for t in aws_cloudwatch_event_target.interruption : t.arn == aws_sqs_queue.interruption.arn])
    error_message = "Every EventBridge rule should target the interruption queue."
  }

  assert {
    condition     = aws_sqs_queue.interruption.sqs_managed_sse_enabled
    error_message = "The interruption queue should be encrypted."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_sqs_queue_policy.interruption.policy).Statement :
      s.Sid == "DenyHTTP" && s.Effect == "Deny"
    ])
    error_message = "The queue policy should deny non-TLS access."
  }
}

run "rejects_unknown_auth" {
  command = plan

  variables {
    controller_auth = "static"
  }

  expect_failures = [var.controller_auth]
}

run "irsa_needs_oidc" {
  command = plan

  variables {
    oidc_issuer_url = null
  }

  expect_failures = [var.controller_auth]
}
