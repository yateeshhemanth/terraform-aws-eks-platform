# terraform-aws-eks-platform

[![ci](https://github.com/yateeshhemanth/terraform-aws-eks-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/yateeshhemanth/terraform-aws-eks-platform/actions/workflows/ci.yml)

Terraform modules for a small EKS platform on AWS: a VPC with public and private subnets across three AZs, an EKS cluster with managed node groups and the core add-ons, the AWS Load Balancer Controller plus cluster-autoscaler installed with Helm, Karpenter as another way to scale nodes, and a GitHub Actions OIDC role for running plans without stored AWS keys. There are also `dev` and `prod` environments that use the modules with different sizing. The modules use plain `aws_*`, `helm_release` and IAM resources instead of wrapping the community modules, so every role, trust policy and subnet tag is visible in the code.

This is a reference project I built to show how I lay out EKS infrastructure. It is generic and not tied to any employer. Read the cost section before you apply it.

## What's in here

```
.
├── modules/
│   ├── vpc/        # VPC, IGW, public/private subnets, NAT, route tables, flow logs, EKS subnet tags
│   ├── eks/        # cluster, KMS secrets encryption, control plane logs, OIDC provider, node groups, add-ons
│   ├── addons/     # AWS Load Balancer Controller and cluster-autoscaler (Helm) with IRSA roles
│   ├── karpenter/  # Karpenter controller, IRSA or Pod Identity, node role, interruption queue
│   └── github-oidc/ # GitHub Actions OIDC provider and a plan role scoped to one repo
├── environments/
│   ├── dev/        # single NAT, small node group, cluster-autoscaler
│   └── prod/       # NAT per AZ, larger node group, Karpenter
├── examples/
│   ├── complete/   # wires the vpc, eks and addons modules together, with a commented S3 backend
│   └── karpenter/  # NodePool and EC2NodeClass YAML, applied with kubectl
├── .github/workflows/
│   ├── ci.yml
│   └── plan.yml.example  # OIDC plan workflow, not enabled
├── .pre-commit-config.yaml
├── .terraform-docs.yml
└── .tflint.hcl
```

```mermaid
flowchart LR
  subgraph vpc["modules/vpc"]
    pub["public subnets<br/>NAT, internet-facing LBs"]
    priv["private subnets<br/>nodes, internal LBs"]
  end
  subgraph eks["modules/eks"]
    cp["EKS control plane"]
    ng["managed node groups"]
    oidc["IAM OIDC provider"]
    addons["vpc-cni, coredns,<br/>kube-proxy, ebs-csi"]
  end
  subgraph extra["modules/addons"]
    lbc["AWS Load Balancer Controller"]
    ca["cluster-autoscaler"]
  end
  priv --> ng
  cp --> ng
  oidc -. IRSA .-> addons
  oidc -. IRSA .-> lbc
  oidc -. IRSA .-> ca
  subgraph kp["modules/karpenter"]
    kc["Karpenter controller"]
    kq["SQS interruption queue<br/>EventBridge rules"]
    kn["Karpenter nodes"]
  end
  oidc -. IRSA or Pod Identity .-> kc
  kq --> kc
  kc --> kn
  priv --> kn
```

`modules/github-oidc` is separate from the cluster. It only creates the GitHub OIDC provider and an IAM role for CI.

## Why separate modules

The VPC changes rarely, the cluster changes on upgrades and node group resizes, and the Helm add-ons change whenever a chart is bumped. Keeping them apart means a chart bump doesn't show a plan full of cluster changes, and the VPC can be reused by something that isn't EKS.

It also keeps providers apart. Only `addons` needs the Helm provider, which needs a working connection to the cluster. If Helm lived in the same module as the cluster, the first plan of a new environment would have to configure Helm against a cluster that doesn't exist yet. With the split, the cluster is created first and the Helm provider in the example reads its endpoint from the `eks` outputs.

The trade-off is that the caller has to pass outputs between modules. `examples/complete` and the two environments show the wiring. Karpenter is its own module for the same reason as the add-ons: it installs a Helm chart and changes on its own schedule.

## Usage

You need Terraform 1.10 or newer, the AWS CLI, and credentials for the account you want to use.

```bash
git clone https://github.com/yateeshhemanth/terraform-aws-eks-platform.git
cd terraform-aws-eks-platform/examples/complete
cp terraform.tfvars.example terraform.tfvars   # edit as needed
terraform init
terraform plan
terraform apply
```

Then point kubectl at the cluster:

```bash
aws eks update-kubeconfig --name platform-dev --region ap-south-1
kubectl get nodes
```

For remote state, uncomment the `backend "s3"` block in `examples/complete/versions.tf`, put in your bucket name and run `terraform init -migrate-state`. It uses S3 lock files (`use_lockfile`), so there is no DynamoDB table to manage.

To call the modules from your own code:

```hcl
module "vpc" {
  source = "github.com/yateeshhemanth/terraform-aws-eks-platform//modules/vpc"

  name               = "platform-prod"
  cluster_name       = "platform-prod"
  cidr_block         = "10.20.0.0/16"
  single_nat_gateway = false
}
```

### Inputs worth knowing

| Variable | Module | Default | Notes |
| --- | --- | --- | --- |
| `az_count` | vpc | 3 | Between 2 and 4 |
| `availability_zones` | vpc | `[]` | Pin AZ names if the subnet layout must never change |
| `single_nat_gateway` | vpc | `true` | `false` gives one NAT gateway per AZ |
| `kubernetes_version` | eks | `1.33` | Check it is still in standard support before using it |
| `authentication_mode` | eks | `API_AND_CONFIG_MAP` | `API`, `API_AND_CONFIG_MAP` or `CONFIG_MAP` |
| `public_access_cidrs` | eks | `["0.0.0.0/0"]` | Restrict to your office or VPN ranges |
| `node_groups` | eks | one `t3.large` group | Map of managed node groups |
| `addon_versions` | eks | EKS defaults | Pin add-on versions if you want repeatable upgrades |
| `enable_cluster_autoscaler` | addons | `true` | Turn off if you use Karpenter |

## Environments

`environments/dev` and `environments/prod` are separate roots that call the same modules. Each has its own state key, so a dev change can't touch prod state.

| | dev | prod |
| --- | --- | --- |
| VPC CIDR | `10.0.0.0/16` | `10.20.0.0/16` |
| NAT gateways | one for all AZs | one per AZ |
| Managed node group | `t3.large`, 1 to 3 nodes, 2 desired | `m6i.large`, 3 to 6 nodes, 3 desired |
| Node scaling | cluster-autoscaler | Karpenter, cluster-autoscaler off |
| Public API endpoint | on, open to `0.0.0.0/0` | on, limited to `public_access_cidrs` |
| Authentication mode | `API_AND_CONFIG_MAP` | `API` (access entries only) |
| Control plane log retention | 14 days | 90 days |
| State key | `eks-platform/dev/terraform.tfstate` | `eks-platform/prod/terraform.tfstate` |

```bash
cd environments/dev
terraform init -backend-config=backend.hcl
terraform plan
```

The backend block in each `versions.tf` is empty, and `backend.hcl` fills it in. The bucket name there is a placeholder (`REPLACE-ME-tfstate-bucket`), so create the bucket and change the name first. For a quick check without a bucket, `terraform init -backend=false` uses local state.

The sizing lives in each environment's `main.tf` rather than in tfvars, so the difference between dev and prod is visible in one diff. The tfvars only set names, CIDRs and the API allow list.

## Karpenter

`modules/karpenter` sets up:

- A controller IAM role. With `controller_auth = "irsa"` (the default) it trusts the cluster OIDC provider for the `karpenter` service account only. With `"pod_identity"` it trusts `pods.eks.amazonaws.com` and the module adds a Pod Identity association instead.
- A node IAM role with an instance profile and an `EC2_LINUX` access entry, so nodes can join the cluster without editing `aws-auth`.
- An SQS queue for interruption events, with EventBridge rules for Spot interruptions, rebalance recommendations, instance state changes, health events and capacity reservation interruptions.
- The Karpenter Helm chart from `oci://public.ecr.aws/karpenter`.

The controller policy follows the CloudFormation template from the Karpenter getting started guide. It can only pass the Karpenter node role, and it can only terminate instances tagged for this cluster.

The NodePool and EC2NodeClass are in `examples/karpenter` as plain YAML. They aren't `kubernetes_manifest` resources because the provider needs the CRDs to exist at plan time, and on a new cluster they don't until the chart is installed. `examples/karpenter/README.md` explains this and the workarounds.

Karpenter finds subnets and security groups by the `karpenter.sh/discovery` tag. The `vpc` and `eks` modules add it when `karpenter_discovery = true`, which prod turns on.

The Karpenter controller runs on the managed node group. If it ran on a node Karpenter manages, it could end up removing its own node.

## GitHub Actions OIDC

`modules/github-oidc` creates the IAM OIDC provider for `token.actions.githubusercontent.com` and a role whose trust policy only accepts tokens from the subjects you list, by default pushes to `main` and pull requests of one repository. The subjects are matched exactly, and wildcards are rejected, so another branch or a fork can't assume the role. The role gets `ReadOnlyAccess`, which is enough for `terraform plan`, and optionally access to the state bucket for reading state and taking the lock.

`.github/workflows/plan.yml.example` shows a workflow that would use the role. It ends in `.example`, so GitHub doesn't run it, and this repo's CI doesn't use any AWS credentials.

The OIDC provider is per account and per URL. If the account already has one for GitHub, set `create_oidc_provider = false` and the module looks it up.

## Pre-commit

```bash
pip install pre-commit
pre-commit install
pre-commit run --all-files
```

The hooks run `terraform fmt`, `tflint`, `terraform-docs` and `checkov`. The input and output tables in each module README are generated by terraform-docs, so change the variable descriptions and rerun it instead of editing the tables.

## Cost warning

This creates things that bill by the hour even when nothing runs on them:

- The EKS control plane is charged per cluster per hour.
- Each NAT gateway is charged per hour plus per GB processed. The default is one NAT gateway.
- The NAT gateway Elastic IPs, CloudWatch log ingestion for flow logs and control plane logs, and the worker nodes and their EBS volumes all add to the bill.

Rough differences between the environments, using public on-demand prices and ignoring data processing:

- Dev runs one NAT gateway and two `t3.large` nodes. It is the cheaper of the two.
- Prod runs three NAT gateways, so it pays for two more NAT gateways every hour, plus three `m6i.large` nodes before Karpenter adds any. Keeping 90 days of control plane logs instead of 14 also costs a little more.
- Karpenter itself doesn't cost anything, but the nodes it launches do, and it can add nodes quickly when pods are pending. The example NodePool sets CPU and memory limits to cap that.
- The SQS queue, EventBridge rules and IAM roles are free or close to it at this scale.

Check the AWS pricing pages for current numbers before applying either environment.

Run `terraform destroy` when you're done testing. Load balancers created later by the AWS Load Balancer Controller from Service or Ingress objects are not in Terraform state, so delete those Kubernetes objects before destroying, or the VPC destroy will hang on leftover ENIs and security groups.

## How this is tested

CI runs on every push and pull request:

- `terraform fmt -check -recursive`
- `terraform init -backend=false` and `terraform validate` for each module, for `examples/complete` and for `environments/dev` and `environments/prod`
- `terraform-docs` in check mode, so the module README tables can't drift from the variables and outputs
- `tflint --recursive` with the recommended Terraform rules and the AWS ruleset
- `checkov` on the whole repo and on `modules/`. Findings that are accepted on purpose have a `#checkov:skip` comment next to the resource with the reason.
- `terraform test` for the `vpc`, `eks`, `addons`, `karpenter` and `github-oidc` modules, using `mock_provider`. The VPC tests check the subnet count, CIDR layout, NAT gateway count and the load balancer subnet tags. The EKS tests check secrets encryption, control plane logging, the four add-ons, that the IRSA trust policies pin the service account and audience, and that the node role doesn't carry the CNI policy. The add-ons tests check the IRSA trust policies and that cluster-autoscaler can be turned off. The Karpenter tests check the IRSA and Pod Identity trust policies, the node role and access entry, that the controller can only pass its own node role, and the interruption queue rules. The GitHub OIDC tests check the audience and that the subject is limited to this repository's `main` branch and pull requests.

These are static checks and mocked tests. CI never runs `terraform apply` against AWS and has no AWS credentials, so nothing here has been applied to a real AWS account from this repo. A green run means the configuration is consistent, not that a cluster came up. It also doesn't pull the Helm charts, because the Helm provider only reads the chart during apply.

## Gotchas

**aws-auth vs access entries.** Older clusters map IAM users and roles to Kubernetes users in the `aws-auth` ConfigMap. Newer clusters can use EKS access entries through the API instead. The module defaults to `API_AND_CONFIG_MAP`, so both work while you migrate. You can move to `API` later, but you can't go back from `API` to a mode that includes `CONFIG_MAP`. The creator of the cluster gets admin through `bootstrap_cluster_creator_admin_permissions`, which is handy at the start but means access depends on who happened to run the apply.

**IRSA trust policy conditions.** An IRSA role's trust policy has to check both `<issuer>:sub` and `<issuer>:aud`. The `sub` value is `system:serviceaccount:<namespace>:<name>`, and without it any pod in the cluster with a service account token for that issuer could assume the role. The condition key uses the issuer without `https://`. Leaving the prefix in is a common mistake, and the role then fails with `AccessDenied` even though the annotation looks right.

**Subnet tags for load balancer discovery.** The AWS Load Balancer Controller finds subnets by tag: `kubernetes.io/role/elb = 1` on public subnets for internet-facing load balancers, and `kubernetes.io/role/internal-elb = 1` on private subnets for internal ones. If the tags are missing, creating a Service of type LoadBalancer or an Ingress fails with a "couldn't find suitable subnets" error. The `kubernetes.io/cluster/<name> = shared` tag is the older tag from the in-tree cloud provider. It is kept because some tools still look at it.

**Add-on order.** Managed nodes stay `NotReady` until the VPC CNI is running, so the node groups wait for the `vpc-cni` add-on. CoreDNS runs as a Deployment and stays Pending until there are nodes, so it waits for the node groups. Getting this order wrong usually shows up as an add-on that sits in `CREATING` until it times out.

**CNI permissions.** The VPC CNI gets its own IRSA role, so the node role doesn't need `AmazonEKS_CNI_Policy`. If the CNI used the node role, every pod on the node could use those permissions through the instance metadata.

**Public API endpoint.** The public endpoint is on by default so kubectl works from a laptop, and `public_access_cidrs` defaults to everywhere. Restrict it, or set `endpoint_public_access = false` and reach the API from inside the VPC or over a VPN. Private access is always on.

**Node group scaling.** `desired_size` is ignored after creation (`ignore_changes`), because cluster-autoscaler changes it and Terraform would otherwise scale the group back on every apply.

## TODO

- Apply this once in a sandbox account and add notes from the real run
- Install the `eks-pod-identity-agent` add-on from the eks module when Karpenter uses Pod Identity
- Customer managed KMS keys for the CloudWatch log groups
- EKS access entries for admin and read-only roles as variables
- VPC endpoints for ECR, S3 and STS so nodes can pull images without going through NAT
- Optional GPU node group with the NVIDIA device plugin

## License

[MIT](LICENSE)
