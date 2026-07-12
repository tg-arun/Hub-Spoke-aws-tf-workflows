provider "aws" {
  region = var.region

  default_tags {
    tags = var.tags
  }
}

data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project}-hub"

  # Spoke resources don't exist yet when this stack applies (Hub goes first),
  # so IAM policies reference them by predicted ARN using the same naming
  # convention used in infra/spoke/main.tf.
  ecr_repo_arns = [
    "arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.project}-service-a",
    "arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.project}-service-b",
  ]

  ecs_cluster_arn         = "arn:aws:ecs:${var.region}:${data.aws_caller_identity.current.account_id}:cluster/${var.project}-spoke-cluster"
  ecs_service_arn_pattern = "arn:aws:ecs:${var.region}:${data.aws_caller_identity.current.account_id}:service/${var.project}-spoke-cluster/*"

  ecs_task_role_arns = [
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-service-a-exec-role",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-service-a-task-role",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-service-b-exec-role",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-service-b-task-role",
  ]

  state_bucket_arn     = "arn:aws:s3:::${var.tfstate_bucket_name}"
  state_lock_table_arn = "arn:aws:dynamodb:${var.region}:${data.aws_caller_identity.current.account_id}:table/${var.tfstate_lock_table_name}"
}

module "hub_vpc" {
  source = "../modules/vpc"

  name                     = local.name_prefix
  cidr_block               = var.hub_cidr_block
  azs                      = var.azs
  create_public_subnets    = true
  public_subnet_cidrs      = var.public_subnet_cidrs
  private_app_subnet_cidrs = []
  tgw_attach_subnet_cidrs  = var.hub_tgw_attach_subnet_cidrs
  enable_nat_gateway       = false # Hub reaches the internet directly via its IGW, no NAT needed

  tags = var.tags
}

module "alb" {
  source = "../modules/alb"

  name                 = "${local.name_prefix}-alb"
  vpc_id               = module.hub_vpc.vpc_id
  public_subnet_ids    = module.hub_vpc.public_subnet_ids
  internal             = false
  enable_https         = var.enable_https
  certificate_arn      = var.certificate_arn
  vpc_cidr_for_targets = var.spoke_cidr_block

  services = {
    service-a = {
      path_pattern      = "/service-a*"
      container_port    = 8080
      health_check_path = "/service-a/"
      priority          = 10
    }
    service-b = {
      path_pattern      = "/service-b*"
      container_port    = 8080
      health_check_path = "/service-b/"
      priority          = 20
    }
  }

  tags = var.tags
}

module "iam_oidc" {
  source = "../modules/iam-oidc"

  create_oidc_provider       = var.create_oidc_provider
  existing_oidc_provider_arn = var.existing_oidc_provider_arn
  github_org                 = var.github_org
  github_repo                = var.github_repo

  terraform_role_name    = "gha-terraform-role"
  deploy_role_name       = "gha-deploy-role"
  terraform_allowed_refs = ["ref:refs/heads/main", "pull_request"]

  state_bucket_arn        = local.state_bucket_arn
  state_lock_table_arn    = local.state_lock_table_arn
  ecr_repository_arns     = local.ecr_repo_arns
  ecs_cluster_arn         = local.ecs_cluster_arn
  ecs_service_arn_pattern = local.ecs_service_arn_pattern
  ecs_task_role_arns      = local.ecs_task_role_arns

  tags = var.tags
}
