# Dev: cheap and easy to reach. One NAT gateway, a small node group scaled by
# cluster-autoscaler, and a public API endpoint.

module "vpc" {
  source = "../../modules/vpc"

  name               = var.name
  cluster_name       = var.name
  cidr_block         = var.vpc_cidr
  single_nat_gateway = true
}

module "eks" {
  source = "../../modules/eks"

  cluster_name           = var.name
  kubernetes_version     = var.kubernetes_version
  private_subnet_ids     = module.vpc.private_subnet_ids
  endpoint_public_access = true
  public_access_cidrs    = var.public_access_cidrs
  log_retention_days     = 14

  node_groups = {
    default = {
      instance_types = ["t3.large"]
      min_size       = 1
      desired_size   = 2
      max_size       = 3
    }
  }
}

module "addons" {
  source = "../../modules/addons"

  cluster_name              = module.eks.cluster_name
  region                    = var.region
  vpc_id                    = module.vpc.vpc_id
  oidc_provider_arn         = module.eks.oidc_provider_arn
  oidc_issuer_url           = module.eks.oidc_issuer_url
  enable_cluster_autoscaler = true
}
