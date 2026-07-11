region      = "us-east-1"
project     = "platform"
environment = "dev"

hub_cidr_block               = "10.0.0.0/16"
azs                            = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs             = ["10.0.0.0/24", "10.0.1.0/24"]
hub_tgw_attach_subnet_cidrs       = ["10.0.10.0/28", "10.0.10.16/28"]

spoke_cidr_block = "10.1.0.0/16"

enable_https     = false
certificate_arn  = ""

# Update with your GitHub org/user and repo name before applying.
github_org  = "enf-sub-org"
github_repo = "arun-aws-iac-assessment"

use_github_oidc            = true
create_oidc_provider          = true
existing_oidc_provider_arn      = ""

tags = {
  Project     = "hub-spoke-ecs-demo"
  Environment = "dev"
  ManagedBy   = "terraform"
  Owner       = "arun"
  CostCenter  = "interview-assignment"
}
