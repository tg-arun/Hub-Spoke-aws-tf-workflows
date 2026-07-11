variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "platform"
}

variable "hub_cidr_block" {
  type    = string
  default = "10.0.0.0/16"
}

variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "hub_tgw_attach_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.10.0/28", "10.0.10.16/28"]
}

# Needs to match spoke/terraform.tfvars — used for the ALB security group
# egress rule, not a resource dependency.
variable "spoke_cidr_block" {
  type    = string
  default = "10.1.0.0/16"
}

variable "enable_https" {
  type    = bool
  default = false
}

variable "certificate_arn" {
  type    = string
  default = ""
}

variable "github_org" {
  type = string
}

variable "github_repo" {
  type = string
}

variable "create_oidc_provider" {
  description = "Set false if the AWS account already has a GitHub OIDC provider (an account can only have one per URL)."
  type        = bool
  default     = true
}

variable "existing_oidc_provider_arn" {
  type    = string
  default = ""
}

variable "tags" {
  type = map(string)
  default = {
    Project     = "hub-spoke-demo"
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}

variable "tfstate_bucket_name" {
  description = "Name of the S3 bucket created by infra/bootstrap."
  type        = string
}

variable "tfstate_lock_table_name" {
  description = "Name of the DynamoDB table created by infra/bootstrap."
  type        = string
}