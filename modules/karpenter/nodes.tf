# Node role
#
# Nodes launched by Karpenter use their own role, separate from the managed
# node group role, so the two can be changed independently. Like the managed
# node role, it doesn't get AmazonEKS_CNI_Policy because the VPC CNI uses IRSA.

resource "aws_iam_role" "node" {
  name = local.node_role_name
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.${data.aws_partition.current.dns_suffix}" }
    }]
  })
  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "node" {
  for_each = toset([
    "AmazonEKSWorkerNodePolicy",
    "AmazonEC2ContainerRegistryPullOnly",
    # Lets you open a shell on a node with SSM Session Manager, so nodes
    # don't need SSH keys or an open port 22.
    "AmazonSSMManagedInstanceCore",
  ])

  role       = aws_iam_role.node.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/${each.value}"
}

# Karpenter v1 creates instance profiles itself and puts this role in them,
# which is why the controller policy allows instance profile actions. The
# profile here is only needed if an EC2NodeClass sets spec.instanceProfile.
resource "aws_iam_instance_profile" "node" {
  name = local.node_role_name
  role = aws_iam_role.node.name
  tags = local.tags
}

# Lets nodes with this role join the cluster. Needs the cluster to use API or
# API_AND_CONFIG_MAP authentication. With CONFIG_MAP only, the role has to be
# added to the aws-auth ConfigMap instead.
resource "aws_eks_access_entry" "node" {
  cluster_name  = var.cluster_name
  principal_arn = aws_iam_role.node.arn
  type          = "EC2_LINUX"
  tags          = local.tags
}

# An account that has never launched Spot instances doesn't have the Spot
# service-linked role yet, and the first Spot launch fails without it.
resource "aws_iam_service_linked_role" "spot" {
  count = var.enable_spot ? 1 : 0

  aws_service_name = "spot.amazonaws.com"
}
