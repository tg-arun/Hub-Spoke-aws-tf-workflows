output "terraform_role_arn" {
  description = "ARN of the IAM role assumed by the Terraform infra workflow. Set as AWS_ROLE_ARN in the terraform-plan/apply GitHub Actions workflows."
  value       = aws_iam_role.terraform.arn
}

output "deploy_role_arn" {
  description = "ARN of the IAM role assumed by the application deploy workflows. Set as AWS_ROLE_ARN in deploy-service-a/b workflows."
  value       = aws_iam_role.deploy.arn
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider used."
  value       = local.oidc_provider_arn
}
