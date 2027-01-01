# karpenter

Karpenter controller with its IAM role (IRSA or EKS Pod Identity), a node role with an instance profile and an EC2_LINUX access entry, the SQS interruption queue with its EventBridge rules, and the Helm release. NodePool and EC2NodeClass manifests are plain YAML in `examples/karpenter`, see the README there for why.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |
| <a name="requirement_helm"></a> [helm](#requirement\_helm) | ~> 3.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |
| <a name="provider_helm"></a> [helm](#provider\_helm) | 3.3.0 |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_endpoint"></a> [cluster\_endpoint](#input\_cluster\_endpoint) | Kubernetes API endpoint of the cluster. | `string` | n/a | yes |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Name of the EKS cluster Karpenter manages nodes for. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | AWS region of the cluster. | `string` | n/a | yes |
| <a name="input_chart_version"></a> [chart\_version](#input\_chart\_version) | Version of the Karpenter Helm chart (oci://public.ecr.aws/karpenter/karpenter). | `string` | `"1.16.0"` | no |
| <a name="input_controller_auth"></a> [controller\_auth](#input\_controller\_auth) | How the Karpenter controller gets AWS credentials: irsa (OIDC trust on the service account) or pod\_identity (EKS Pod Identity association). | `string` | `"irsa"` | no |
| <a name="input_enable_spot"></a> [enable\_spot](#input\_enable\_spot) | Create the EC2 Spot service-linked role. Needed before Karpenter can launch Spot instances in an account that has never used Spot. | `bool` | `false` | no |
| <a name="input_namespace"></a> [namespace](#input\_namespace) | Namespace for the Karpenter controller. | `string` | `"kube-system"` | no |
| <a name="input_node_role_name"></a> [node\_role\_name](#input\_node\_role\_name) | Name of the IAM role for nodes launched by Karpenter. Defaults to <cluster\_name>-karpenter-node. | `string` | `null` | no |
| <a name="input_oidc_issuer_url"></a> [oidc\_issuer\_url](#input\_oidc\_issuer\_url) | OIDC issuer URL of the cluster (output of the eks module). Only used when controller\_auth is irsa. | `string` | `null` | no |
| <a name="input_oidc_provider_arn"></a> [oidc\_provider\_arn](#input\_oidc\_provider\_arn) | ARN of the cluster's IAM OIDC provider (output of the eks module). Only used when controller\_auth is irsa. | `string` | `null` | no |
| <a name="input_replicas"></a> [replicas](#input\_replicas) | Number of controller replicas. Two is the usual choice so one can restart without pausing scaling. | `number` | `2` | no |
| <a name="input_service_account_name"></a> [service\_account\_name](#input\_service\_account\_name) | Service account used by the Karpenter controller. | `string` | `"karpenter"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags for IAM, SQS and EventBridge resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_controller_auth"></a> [controller\_auth](#output\_controller\_auth) | How the controller gets AWS credentials: irsa or pod\_identity. |
| <a name="output_controller_role_arn"></a> [controller\_role\_arn](#output\_controller\_role\_arn) | IAM role used by the Karpenter controller. |
| <a name="output_interruption_queue_arn"></a> [interruption\_queue\_arn](#output\_interruption\_queue\_arn) | ARN of the interruption queue. |
| <a name="output_interruption_queue_name"></a> [interruption\_queue\_name](#output\_interruption\_queue\_name) | SQS queue that receives interruption events. |
| <a name="output_node_instance_profile_name"></a> [node\_instance\_profile\_name](#output\_node\_instance\_profile\_name) | Instance profile for the Karpenter node role, only needed if an EC2NodeClass sets spec.instanceProfile. |
| <a name="output_node_role_arn"></a> [node\_role\_arn](#output\_node\_role\_arn) | IAM role ARN for nodes launched by Karpenter. |
| <a name="output_node_role_name"></a> [node\_role\_name](#output\_node\_role\_name) | IAM role name for nodes launched by Karpenter. Use it in EC2NodeClass spec.role. |
<!-- END_TF_DOCS -->
