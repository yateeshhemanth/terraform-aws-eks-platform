# vpc

VPC across two to four AZs with public and private subnets, NAT gateways, route tables, flow logs and the subnet tags the AWS Load Balancer Controller and Karpenter look for.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | EKS cluster name. Used for the kubernetes.io/cluster/<name> subnet tag. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for the VPC and its resources. | `string` | n/a | yes |
| <a name="input_availability_zones"></a> [availability\_zones](#input\_availability\_zones) | AZ names to use, for example ["ap-south-1a", "ap-south-1b", "ap-south-1c"]. Empty picks the first az\_count available AZs in the region. Pin these if the subnet layout must never change. | `list(string)` | `[]` | no |
| <a name="input_az_count"></a> [az\_count](#input\_az\_count) | Number of availability zones to spread subnets across. | `number` | `3` | no |
| <a name="input_cidr_block"></a> [cidr\_block](#input\_cidr\_block) | VPC CIDR. Must be large enough for the public and private subnets (a /16 is comfortable). | `string` | `"10.0.0.0/16"` | no |
| <a name="input_enable_flow_logs"></a> [enable\_flow\_logs](#input\_enable\_flow\_logs) | Send VPC flow logs to CloudWatch Logs. | `bool` | `true` | no |
| <a name="input_flow_logs_retention_days"></a> [flow\_logs\_retention\_days](#input\_flow\_logs\_retention\_days) | Retention for the flow logs log group. | `number` | `30` | no |
| <a name="input_karpenter_discovery"></a> [karpenter\_discovery](#input\_karpenter\_discovery) | Tag private subnets with karpenter.sh/discovery=<cluster\_name>, so an EC2NodeClass can select them by tag. | `bool` | `false` | no |
| <a name="input_single_nat_gateway"></a> [single\_nat\_gateway](#input\_single\_nat\_gateway) | Use one NAT gateway for all private subnets (cheaper) instead of one per AZ (survives an AZ failure). | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags for every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_availability_zones"></a> [availability\_zones](#output\_availability\_zones) | AZs the subnets were placed in. |
| <a name="output_nat_gateway_public_ips"></a> [nat\_gateway\_public\_ips](#output\_nat\_gateway\_public\_ips) | Public IPs of the NAT gateways. Useful for allow-listing egress. |
| <a name="output_private_subnet_ids"></a> [private\_subnet\_ids](#output\_private\_subnet\_ids) | Private subnet IDs, one per AZ. Use these for node groups. |
| <a name="output_public_subnet_ids"></a> [public\_subnet\_ids](#output\_public\_subnet\_ids) | Public subnet IDs, one per AZ. |
| <a name="output_vpc_cidr_block"></a> [vpc\_cidr\_block](#output\_vpc\_cidr\_block) | CIDR block of the VPC. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | ID of the VPC. |
<!-- END_TF_DOCS -->
