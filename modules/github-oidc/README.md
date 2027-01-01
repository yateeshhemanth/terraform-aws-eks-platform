# github-oidc

IAM OIDC provider for GitHub Actions and a role that only the listed repository and branches or pull requests can assume, so CI can run terraform plan without stored AWS keys.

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
| <a name="input_github_repository"></a> [github\_repository](#input\_github\_repository) | Repository allowed to assume the role, as owner/name. | `string` | n/a | yes |
| <a name="input_allowed_subjects"></a> [allowed\_subjects](#input\_allowed\_subjects) | Subject suffixes allowed after repo:<owner>/<name>:. Use ref:refs/heads/main for pushes to main, pull\_request for pull requests, or environment:<name> for a GitHub environment. Wildcards are not allowed, so a fork or another branch can't match by accident. | `list(string)` | <pre>[<br/>  "ref:refs/heads/main",<br/>  "pull_request"<br/>]</pre> | no |
| <a name="input_attach_read_only_policy"></a> [attach\_read\_only\_policy](#input\_attach\_read\_only\_policy) | Attach the AWS managed ReadOnlyAccess policy, which is enough for terraform plan. Don't attach it to a role that applies. | `bool` | `true` | no |
| <a name="input_create_oidc_provider"></a> [create\_oidc\_provider](#input\_create\_oidc\_provider) | Create the IAM OIDC provider for GitHub. Set false if the account already has one, since AWS allows only one per URL. | `bool` | `true` | no |
| <a name="input_max_session_duration"></a> [max\_session\_duration](#input\_max\_session\_duration) | Maximum session length in seconds for the role. | `number` | `3600` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of the IAM role GitHub Actions assumes. | `string` | `"github-actions-terraform-plan"` | no |
| <a name="input_state_bucket_arn"></a> [state\_bucket\_arn](#input\_state\_bucket\_arn) | ARN of the S3 bucket holding Terraform state. When set, the role can read and write state and lock files in it. Leave null if state is local. | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags for IAM resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_allowed_subjects"></a> [allowed\_subjects](#output\_allowed\_subjects) | Full sub values the trust policy accepts. |
| <a name="output_oidc_provider_arn"></a> [oidc\_provider\_arn](#output\_oidc\_provider\_arn) | ARN of the GitHub OIDC provider, created or looked up. |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | ARN of the role GitHub Actions assumes. Put it in the workflow's role-to-assume. |
| <a name="output_role_name"></a> [role\_name](#output\_role\_name) | Name of the role GitHub Actions assumes. |
<!-- END_TF_DOCS -->
