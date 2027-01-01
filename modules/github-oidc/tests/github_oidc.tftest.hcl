# Plan-only tests with mocked providers. Nothing is created and no
# credentials are needed.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
}

mock_provider "tls" {
  mock_data "tls_certificate" {
    defaults = {
      certificates = [{ sha1_fingerprint = "6938fd4d98bab03faadb97b34396831e3780aea1" }]
    }
  }
}

variables {
  github_repository = "yateeshhemanth/terraform-aws-eks-platform"
}

# The provider ARN is only known after apply.
override_resource {
  target          = aws_iam_openid_connect_provider.github[0]
  override_during = plan
  values = {
    arn = "arn:aws:iam::111122223333:oidc-provider/token.actions.githubusercontent.com"
  }
}

run "trust_is_scoped_to_repo_and_branch" {
  command = plan

  assert {
    condition     = aws_iam_openid_connect_provider.github[0].url == "https://token.actions.githubusercontent.com"
    error_message = "The OIDC provider should be for token.actions.githubusercontent.com."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Principal.Federated == "arn:aws:iam::111122223333:oidc-provider/token.actions.githubusercontent.com"
    error_message = "The role must trust the GitHub OIDC provider."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:aud"] == "sts.amazonaws.com"
    error_message = "The trust policy must check the sts.amazonaws.com audience."
  }

  assert {
    condition = toset(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:sub"]) == toset([
      "repo:yateeshhemanth/terraform-aws-eks-platform:ref:refs/heads/main",
      "repo:yateeshhemanth/terraform-aws-eks-platform:pull_request",
    ])
    error_message = "The trust policy must only allow main and pull requests of this repository."
  }

  assert {
    condition     = !can(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringLike)
    error_message = "The trust policy should not use StringLike, which would allow wildcard subjects."
  }
}

run "read_only_by_default" {
  command = plan

  assert {
    condition     = aws_iam_role_policy_attachment.read_only[0].policy_arn == "arn:aws:iam::aws:policy/ReadOnlyAccess"
    error_message = "The plan role should get ReadOnlyAccess by default."
  }

  assert {
    condition     = length(aws_iam_role_policy.state) == 0
    error_message = "No state bucket policy should be created without state_bucket_arn."
  }
}

run "state_bucket_access" {
  command = plan

  variables {
    state_bucket_arn = "arn:aws:s3:::REPLACE-ME-tfstate-bucket"
  }

  assert {
    condition     = length(aws_iam_role_policy.state) == 1
    error_message = "Setting state_bucket_arn should add access to the state bucket."
  }
}

run "rejects_wildcard_subject" {
  command = plan

  variables {
    allowed_subjects = ["*"]
  }

  expect_failures = [var.allowed_subjects]
}

run "rejects_bad_repository" {
  command = plan

  variables {
    github_repository = "not-a-repo"
  }

  expect_failures = [var.github_repository]
}
