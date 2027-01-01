# Placeholder bucket. Create it first and put your own name here.
# Prod state is kept apart from dev by the key, and ideally in its own bucket.
bucket       = "REPLACE-ME-tfstate-bucket"
key          = "eks-platform/prod/terraform.tfstate"
region       = "ap-south-1"
encrypt      = true
use_lockfile = true
