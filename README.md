# terraform-aws-eks-platform

[![ci](https://github.com/yateeshhemanth/terraform-aws-eks-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/yateeshhemanth/terraform-aws-eks-platform/actions/workflows/ci.yml)

Terraform modules for a small EKS platform on AWS: a VPC with public and private subnets across three AZs, an EKS cluster with managed node groups and the core add-ons, and the AWS Load Balancer Controller plus cluster-autoscaler installed with Helm. The modules use plain `aws_*`, `helm_release` and IAM resources instead of wrapping the community modules, so every role, trust policy and subnet tag is visible in the code.

This is a reference project I built to show how I lay out EKS infrastructure. It is generic and not tied to any employer. Read the cost section before you apply it.

## What's in here

```
.
├── modules/
│   ├── vpc/        # VPC, IGW, public/private subnets, NAT, route tables, flow logs, EKS subnet tags
│   ├── eks/        # cluster, KMS secrets encryption, control plane logs, OIDC provider, node groups, add-ons
│   └── addons/     # AWS Load Balancer Controller and cluster-autoscaler (Helm) with IRSA roles
├── examples/
│   └── complete/   # wires the three modules together, with a commented S3 backend
├── .github/workflows/ci.yml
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
```

## Why three modules

The VPC changes rarely, the cluster changes on upgrades and node group resizes, and the Helm add-ons change whenever a chart is bumped. Keeping them apart means a chart bump doesn't show a plan full of cluster changes, and the VPC can be reused by something that isn't EKS.

It also keeps providers apart. Only `addons` needs the Helm provider, which needs a working connection to the cluster. If Helm lived in the same module as the cluster, the first plan of a new environment would have to configure Helm against a cluster that doesn't exist yet. With the split, the cluster is created first and the Helm provider in the example reads its endpoint from the `eks` outputs.

The trade-off is that the caller has to pass outputs between modules. `examples/complete` shows the wiring.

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

## Cost warning

This creates things that bill by the hour even when nothing runs on them:

- The EKS control plane is charged per cluster per hour.
- Each NAT gateway is charged per hour plus per GB processed. The default is one NAT gateway.
- The NAT gateway Elastic IPs, CloudWatch log ingestion for flow logs and control plane logs, and the worker nodes and their EBS volumes all add to the bill.

Run `terraform destroy` when you're done testing. Load balancers created later by the AWS Load Balancer Controller from Service or Ingress objects are not in Terraform state, so delete those Kubernetes objects before destroying, or the VPC destroy will hang on leftover ENIs and security groups.

## How this is tested

CI runs on every push and pull request:

- `terraform fmt -check -recursive`
- `terraform init -backend=false` and `terraform validate` for each module and for `examples/complete`
- `tflint --recursive` with the recommended Terraform rules and the AWS ruleset
- `checkov` on the whole repo and on `modules/`. Findings that are accepted on purpose have a `#checkov:skip` comment next to the resource with the reason.
- `terraform test` for the `vpc` and `eks` modules, using `mock_provider`. The VPC tests check the subnet count, CIDR layout, NAT gateway count and the load balancer subnet tags. The EKS tests check secrets encryption, control plane logging, the four add-ons, that the IRSA trust policies pin the service account and audience, and that the node role doesn't carry the CNI policy.

These are static checks and mocked, plan-only tests. CI never runs `terraform apply` and has no AWS credentials, so nothing here has been applied to a real AWS account from this repo. A green run means the configuration is consistent, not that a cluster came up.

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
- Karpenter as an alternative to cluster-autoscaler
- Customer managed KMS keys for the CloudWatch log groups
- EKS access entries for admin and read-only roles as variables
- VPC endpoints for ECR, S3 and STS so nodes can pull images without going through NAT
- Optional GPU node group with the NVIDIA device plugin

## License

[MIT](LICENSE)
