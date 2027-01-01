# Prod: one NAT gateway per AZ, a bigger on-demand node group for system pods
# and Karpenter, and Karpenter for everything else. The public API endpoint
# stays on but only for the CIDRs in public_access_cidrs.

module "vpc" {
  source = "../../modules/vpc"

  name                = var.name
  cluster_name        = var.name
  cidr_block          = var.vpc_cidr
  single_nat_gateway  = false
  karpenter_discovery = true
}

module "eks" {
  source = "../../modules/eks"

  cluster_name           = var.name
  kubernetes_version     = var.kubernetes_version
  private_subnet_ids     = module.vpc.private_subnet_ids
  endpoint_public_access = true
  public_access_cidrs    = var.public_access_cidrs
  authentication_mode    = "API"
  log_retention_days     = 90
  karpenter_discovery    = true

  node_groups = {
    system = {
      instance_types = ["m6i.large"]
      min_size       = 3
      desired_size   = 3
      max_size       = 6
      labels = {
        role = "system"
      }
    }
  }
}

module "addons" {
  source = "../../modules/addons"

  cluster_name      = module.eks.cluster_name
  region            = var.region
  vpc_id            = module.vpc.vpc_id
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer_url   = module.eks.oidc_issuer_url
  # Karpenter scales the workloads, so cluster-autoscaler stays off.
  enable_cluster_autoscaler = false
}

module "karpenter" {
  source = "../../modules/karpenter"

  cluster_name      = module.eks.cluster_name
  cluster_endpoint  = module.eks.cluster_endpoint
  region            = var.region
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer_url   = module.eks.oidc_issuer_url
  enable_spot       = true
}
