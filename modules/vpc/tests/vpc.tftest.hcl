# Plan-only tests with a mocked AWS provider. Nothing is created and no
# credentials are needed.

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
    }
  }
}

variables {
  name         = "platform-dev"
  cluster_name = "platform-dev"
}

run "three_azs_single_nat" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3
    error_message = "Expected 3 public and 3 private subnets."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "single_nat_gateway defaults to true, so there should be one NAT gateway."
  }

  assert {
    condition     = aws_subnet.public[0].cidr_block == "10.0.0.0/19" && aws_subnet.private[0].cidr_block == "10.0.96.0/19"
    error_message = "Subnet CIDRs are not carved out of the VPC CIDR as expected."
  }

  assert {
    condition     = length(distinct(concat(aws_subnet.public[*].cidr_block, aws_subnet.private[*].cidr_block))) == 6
    error_message = "Subnet CIDRs overlap."
  }
}

run "subnets_are_tagged_for_load_balancers" {
  command = plan

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.tags["kubernetes.io/role/elb"] == "1"])
    error_message = "Public subnets need kubernetes.io/role/elb=1 for internet-facing load balancers."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.private : s.tags["kubernetes.io/role/internal-elb"] == "1"])
    error_message = "Private subnets need kubernetes.io/role/internal-elb=1 for internal load balancers."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.private : s.tags["kubernetes.io/cluster/platform-dev"] == "shared"])
    error_message = "Private subnets are missing the cluster tag."
  }
}

run "nat_gateway_per_az" {
  command = plan

  variables {
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3 && length(aws_eip.nat) == 3
    error_message = "Expected one NAT gateway and EIP per AZ."
  }
}

run "rejects_one_az" {
  command = plan

  variables {
    az_count = 1
  }

  expect_failures = [var.az_count]
}
