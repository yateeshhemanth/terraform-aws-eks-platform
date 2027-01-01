# Plan-only tests with mocked providers. Nothing is created and no
# credentials are needed.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
}

mock_provider "tls" {
  mock_data "tls_certificate" {
    defaults = {
      certificates = [{ sha1_fingerprint = "9e99a48a9960b14926bb7f3b02e22da2b0ab7280" }]
    }
  }
}

# The issuer and the OIDC provider ARN are only known after apply, so give
# them fixed placeholder values during plan.
override_resource {
  target          = aws_eks_cluster.this
  override_during = plan
  values = {
    identity = [{
      oidc = [{
        issuer = "https://oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
      }]
    }]
  }
}

override_resource {
  target          = aws_iam_openid_connect_provider.this
  override_during = plan
  values = {
    arn = "arn:aws:iam::111122223333:oidc-provider/oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
  }
}

variables {
  cluster_name       = "platform-dev"
  private_subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
}

run "cluster_defaults" {
  command = plan

  assert {
    condition     = aws_eks_cluster.this.vpc_config[0].endpoint_private_access == true
    error_message = "Private endpoint access should always be enabled."
  }

  assert {
    condition     = one(aws_eks_cluster.this.encryption_config).resources == toset(["secrets"])
    error_message = "Kubernetes secrets should be encrypted with the KMS key."
  }

  assert {
    condition     = length(aws_eks_cluster.this.enabled_cluster_log_types) == 5
    error_message = "All five control plane log types should be enabled by default."
  }

  assert {
    condition     = aws_kms_key.secrets.enable_key_rotation
    error_message = "The secrets KMS key should have rotation enabled."
  }
}

run "core_addons_installed" {
  command = plan

  assert {
    condition = toset([
      aws_eks_addon.vpc_cni.addon_name,
      aws_eks_addon.coredns.addon_name,
      aws_eks_addon.kube_proxy.addon_name,
      aws_eks_addon.ebs_csi.addon_name,
    ]) == toset(["vpc-cni", "coredns", "kube-proxy", "aws-ebs-csi-driver"])
    error_message = "Expected the vpc-cni, coredns, kube-proxy and ebs-csi add-ons."
  }
}

run "irsa_trust_is_scoped_to_service_account" {
  command = plan

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.addon_irsa["ebs_csi"].assume_role_policy).Statement :
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:sub"], "") == "system:serviceaccount:kube-system:ebs-csi-controller-sa"
    ])
    error_message = "The EBS CSI role trust policy must pin the ebs-csi-controller-sa service account, without the https:// prefix."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_iam_role.addon_irsa["vpc_cni"].assume_role_policy).Statement :
      try(s.Condition.StringEquals["oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE:aud"], "") == "sts.amazonaws.com"
    ])
    error_message = "The VPC CNI role trust policy must check the sts.amazonaws.com audience."
  }

  assert {
    condition     = jsondecode(aws_iam_role.addon_irsa["vpc_cni"].assume_role_policy).Statement[0].Principal.Federated == "arn:aws:iam::111122223333:oidc-provider/oidc.eks.ap-south-1.amazonaws.com/id/EXAMPLE"
    error_message = "The VPC CNI role must trust this cluster's OIDC provider."
  }
}

run "node_role_has_no_cni_policy" {
  command = plan

  assert {
    condition     = !contains([for a in aws_iam_role_policy_attachment.node : a.policy_arn], "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy")
    error_message = "The node role should not carry AmazonEKS_CNI_Policy; the CNI uses IRSA."
  }
}

run "rejects_unknown_auth_mode" {
  command = plan

  variables {
    authentication_mode = "CONFIGMAP"
  }

  expect_failures = [var.authentication_mode]
}
