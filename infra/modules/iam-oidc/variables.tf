variable "create_oidc_provider" {
  description = "Whether to create the GitHub OIDC provider. Set false if it already exists in the account (an account can only have one), and pass its ARN via existing_oidc_provider_arn instead."
  type        = bool
  default     = true
}

variable "existing_oidc_provider_arn" {
  description = "ARN of an existing GitHub OIDC provider, used when create_oidc_provider = false."
  type        = string
  default     = ""
}

variable "github_org" {
  description = "GitHub organization or user that owns the repository."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name (without org prefix)."
  type        = string
}

variable "terraform_role_name" {
  description = "Name for the IAM role assumed by the Terraform (infra) GitHub Actions workflow."
  type        = string
  default     = "gha-terraform-role"
}

variable "deploy_role_name" {
  description = "Name for the IAM role assumed by the application deploy GitHub Actions workflow."
  type        = string
  default     = "gha-deploy-role"
}

variable "terraform_allowed_refs" {
  description = "Git refs allowed to assume the Terraform role (e.g. [\"ref:refs/heads/main\"]). Keeps feature branches from being able to apply infra changes."
  type        = list(string)
  default     = ["ref:refs/heads/main"]
}

variable "deploy_allowed_refs" {
  description = "Git refs allowed to assume the deploy role."
  type        = list(string)
  default     = ["ref:refs/heads/main"]
}

variable "state_bucket_arn" {
  description = "ARN of the Terraform remote state S3 bucket (for scoping the Terraform role's backend access)."
  type        = string
}

variable "state_lock_table_arn" {
  description = "ARN of the DynamoDB state lock table."
  type        = string
}

variable "ecr_repository_arns" {
  description = "ARNs of the ECR repositories the deploy role is allowed to push to."
  type        = list(string)
}

variable "ecs_cluster_arn" {
  description = "ARN of the ECS cluster the deploy role is allowed to update services in."
  type        = string
}

variable "ecs_service_arn_pattern" {
  description = "ARN pattern matching ECS service resources (arn:...:service/<cluster>/*), used to scope ecs:UpdateService. Distinct from ecs_cluster_arn since ECS service ARNs use a service/ prefix, not cluster/."
  type        = string
}
variable "ecs_task_role_arns" {
  description = "ARNs of the ECS task/execution roles the deploy role needs iam:PassRole on (scoped, not wildcarded)."
  type        = list(string)
}

variable "tags" {
  description = "Common tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
