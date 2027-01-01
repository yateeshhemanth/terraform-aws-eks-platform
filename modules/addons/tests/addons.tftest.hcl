# Plan-only tests with mocked providers. Nothing is created, no cluster is
# contacted and no credentials are needed.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
}

mock_provider "helm" {}

variables {
  cluster_name      = "platform-dev"
  region            = "ap-south-1"
  vpc_id            = "vpc-0123456789abcdef0"
  oidc_provider_arn = "arn:aws:iam::111122223333:oidc-provider/oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
  oidc_issuer_url   = "https://oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
}

run "both_addons_installed_by_default" {
  command = plan

  assert {
    condition     = length(helm_release.lb_controller) == 1 && length(helm_release.cluster_autoscaler) == 1
    error_message = "Expected the load balancer controller and cluster-autoscaler to be installed by default."
  }

  assert {
    condition     = helm_release.lb_controller[0].namespace == "kube-system" && helm_release.cluster_autoscaler[0].namespace == "kube-system"
    error_message = "Add-ons should be installed in kube-system."
  }
}

run "irsa_trust_is_scoped_to_service_account" {
  command = plan

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.lb_controller[0].assume_role_policy).Statement :
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:sub"], "") == "system:serviceaccount:kube-system:aws-load-balancer-controller"
    ])
    error_message = "The load balancer controller role must pin its service account, without the https:// prefix."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.cluster_autoscaler[0].assume_role_policy).Statement :
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:aud"], "") == "sts.amazonaws.com"
    ])
    error_message = "The cluster-autoscaler role must check the sts.amazonaws.com audience."
  }

  assert {
    condition     = jsondecode(aws_iam_role.cluster_autoscaler[0].assume_role_policy).Statement[0].Principal.Federated == var.oidc_provider_arn
    error_message = "The cluster-autoscaler role must trust the cluster's OIDC provider."
  }

  assert {
    condition     = jsondecode(aws_iam_role.lb_controller[0].assume_role_policy).Statement[0].Action == "sts:AssumeRoleWithWebIdentity"
    error_message = "IRSA roles must only allow AssumeRoleWithWebIdentity."
  }
}

run "autoscaler_can_only_scale_this_cluster" {
  command = plan

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_policy.cluster_autoscaler[0].policy).Statement :
      s.Sid == "Scale" && try(s.Condition.StringEquals["autoscaling:ResourceTag/k8s.io/cluster-autoscaler/platform-dev"], "") == "owned"
    ])
    error_message = "cluster-autoscaler write actions must be limited to groups tagged for this cluster."
  }
}

run "cluster_autoscaler_can_be_turned_off" {
  command = plan

  variables {
    enable_cluster_autoscaler = false
  }

  assert {
    condition     = length(helm_release.cluster_autoscaler) == 0 && length(aws_iam_role.cluster_autoscaler) == 0
    error_message = "Disabling cluster-autoscaler should remove its release and role."
  }

  assert {
    condition     = length(helm_release.lb_controller) == 1
    error_message = "Disabling cluster-autoscaler should not touch the load balancer controller."
  }

  assert {
    condition     = output.cluster_autoscaler_role_arn == null
    error_message = "cluster_autoscaler_role_arn should be null when cluster-autoscaler is disabled."
  }
}
