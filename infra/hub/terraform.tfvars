region  = "ap-south-1"
project = "platform"

hub_cidr_block              = "10.0.0.0/16"
azs                         = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs         = ["10.0.0.0/24", "10.0.1.0/24"]
hub_tgw_attach_subnet_cidrs = ["10.0.10.0/28", "10.0.10.16/28"]

spoke_cidr_block = "10.1.0.0/16"

enable_https    = false
certificate_arn = ""

github_org  = "enf-sub-org"
github_repo = "arun-aws-iac-assessment"

create_oidc_provider       = true
existing_oidc_provider_arn = ""

tfstate_bucket_name      = "hub-spoke-demo-tfstate-629624132734"
tfstate_lock_table_name  = "hub-spoke-demo-tfstate-lock"

tags = {
  Project     = "hub-spoke-demo"
  Environment = "dev"
  ManagedBy   = "terraform"
}
# verifying CI/CD OIDC auth
