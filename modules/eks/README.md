# eks

EKS control plane with KMS encryption for secrets, control plane logs, the IAM OIDC provider for IRSA, managed node groups and the vpc-cni, kube-proxy, coredns and ebs-csi add-ons.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | ~> 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |
| <a name="provider_tls"></a> [tls](#provider\_tls) | 4.4.2 |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Name of the EKS cluster. | `string` | n/a | yes |
| <a name="input_private_subnet_ids"></a> [private\_subnet\_ids](#input\_private\_subnet\_ids) | Private subnets for the control plane ENIs and the managed node groups. | `list(string)` | n/a | yes |
| <a name="input_addon_versions"></a> [addon\_versions](#input\_addon\_versions) | Optional pinned versions for the managed add-ons. Null lets EKS pick the default for the cluster version. | <pre>object({<br/>    vpc_cni    = optional(string)<br/>    coredns    = optional(string)<br/>    kube_proxy = optional(string)<br/>    ebs_csi    = optional(string)<br/>  })</pre> | `{}` | no |
| <a name="input_authentication_mode"></a> [authentication\_mode](#input\_authentication\_mode) | How IAM principals get Kubernetes access: API (access entries only), API\_AND\_CONFIG\_MAP, or CONFIG\_MAP (legacy aws-auth). | `string` | `"API_AND_CONFIG_MAP"` | no |
| <a name="input_enabled_log_types"></a> [enabled\_log\_types](#input\_enabled\_log\_types) | Control plane log types sent to CloudWatch Logs. | `list(string)` | <pre>[<br/>  "api",<br/>  "audit",<br/>  "authenticator",<br/>  "controllerManager",<br/>  "scheduler"<br/>]</pre> | no |
| <a name="input_endpoint_public_access"></a> [endpoint\_public\_access](#input\_endpoint\_public\_access) | Expose the Kubernetes API on a public endpoint. Private access is always on. | `bool` | `true` | no |
| <a name="input_karpenter_discovery"></a> [karpenter\_discovery](#input\_karpenter\_discovery) | Tag the cluster security group with karpenter.sh/discovery=<cluster\_name>, so an EC2NodeClass can select it by tag. | `bool` | `false` | no |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | Kubernetes minor version for the control plane, for example 1.33. | `string` | `"1.33"` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Retention for the control plane log group. | `number` | `30` | no |
| <a name="input_node_groups"></a> [node\_groups](#input\_node\_groups) | Managed node groups keyed by name. | <pre>map(object({<br/>    instance_types = optional(list(string), ["t3.large"])<br/>    capacity_type  = optional(string, "ON_DEMAND")<br/>    ami_type       = optional(string, "AL2023_x86_64_STANDARD")<br/>    disk_size      = optional(number, 50)<br/>    min_size       = optional(number, 1)<br/>    desired_size   = optional(number, 2)<br/>    max_size       = optional(number, 4)<br/>    labels         = optional(map(string), {})<br/>  }))</pre> | <pre>{<br/>  "default": {}<br/>}</pre> | no |
| <a name="input_public_access_cidrs"></a> [public\_access\_cidrs](#input\_public\_access\_cidrs) | CIDRs allowed to reach the public API endpoint. Restrict this to your office or VPN ranges. | `list(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags for every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_certificate_authority_data"></a> [cluster\_certificate\_authority\_data](#output\_cluster\_certificate\_authority\_data) | Base64 encoded CA certificate of the cluster. |
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | Kubernetes API endpoint. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Name of the EKS cluster. |
| <a name="output_cluster_security_group_id"></a> [cluster\_security\_group\_id](#output\_cluster\_security\_group\_id) | Security group EKS created for control plane to node traffic. |
| <a name="output_cluster_version"></a> [cluster\_version](#output\_cluster\_version) | Kubernetes version of the control plane. |
| <a name="output_node_group_names"></a> [node\_group\_names](#output\_node\_group\_names) | Names of the managed node groups. |
| <a name="output_node_role_arn"></a> [node\_role\_arn](#output\_node\_role\_arn) | IAM role used by the managed node groups. |
| <a name="output_oidc_issuer_url"></a> [oidc\_issuer\_url](#output\_oidc\_issuer\_url) | OIDC issuer URL of the cluster. |
| <a name="output_oidc_provider_arn"></a> [oidc\_provider\_arn](#output\_oidc\_provider\_arn) | ARN of the IAM OIDC provider. Used to build IRSA trust policies. |
<!-- END_TF_DOCS -->
