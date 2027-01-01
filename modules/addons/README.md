# addons

AWS Load Balancer Controller and cluster-autoscaler, installed with Helm, each with its own IRSA role.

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
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Name of the EKS cluster. | `string` | n/a | yes |
| <a name="input_oidc_issuer_url"></a> [oidc\_issuer\_url](#input\_oidc\_issuer\_url) | OIDC issuer URL of the cluster (output of the eks module). | `string` | n/a | yes |
| <a name="input_oidc_provider_arn"></a> [oidc\_provider\_arn](#input\_oidc\_provider\_arn) | ARN of the cluster's IAM OIDC provider (output of the eks module). | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | AWS region of the cluster. Passed to the controllers. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC of the cluster. The load balancer controller needs it for subnet discovery. | `string` | n/a | yes |
| <a name="input_cluster_autoscaler_chart_version"></a> [cluster\_autoscaler\_chart\_version](#input\_cluster\_autoscaler\_chart\_version) | Chart version of cluster-autoscaler. | `string` | `"9.61.0"` | no |
| <a name="input_enable_cluster_autoscaler"></a> [enable\_cluster\_autoscaler](#input\_enable\_cluster\_autoscaler) | Install cluster-autoscaler. Leave it off if you use Karpenter instead. | `bool` | `true` | no |
| <a name="input_enable_lb_controller"></a> [enable\_lb\_controller](#input\_enable\_lb\_controller) | Install the AWS Load Balancer Controller. | `bool` | `true` | no |
| <a name="input_lb_controller_chart_version"></a> [lb\_controller\_chart\_version](#input\_lb\_controller\_chart\_version) | Chart version of aws-load-balancer-controller. | `string` | `"3.8.0"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags for IAM resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_autoscaler_role_arn"></a> [cluster\_autoscaler\_role\_arn](#output\_cluster\_autoscaler\_role\_arn) | IRSA role used by cluster-autoscaler, or null if disabled. |
| <a name="output_lb_controller_role_arn"></a> [lb\_controller\_role\_arn](#output\_lb\_controller\_role\_arn) | IRSA role used by the AWS Load Balancer Controller, or null if disabled. |
<!-- END_TF_DOCS -->
