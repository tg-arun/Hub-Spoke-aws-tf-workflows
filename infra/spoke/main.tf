provider "aws" {
  region = var.region

  default_tags {
    tags = var.tags
  }
}

# Reads the Hub stack's outputs. Hub is applied first and has no
# dependency on the Spoke, so this is a read-only lookup, not a circular
# dependency.
data "terraform_remote_state" "hub" {
  backend = "s3"

  config = {
    bucket = var.hub_state_bucket
    key    = "hub/terraform.tfstate"
    region = var.region
  }
}

locals {
  name_prefix = "${var.project}-spoke"
}

module "spoke_vpc" {
  source = "../modules/vpc"

  name                      = local.name_prefix
  cidr_block                = var.spoke_cidr_block
  azs                       = var.azs
  create_public_subnets     = true # needed to host the NAT Gateway
  public_subnet_cidrs       = var.spoke_public_subnet_cidrs
  private_app_subnet_cidrs  = var.private_app_subnet_cidrs
  tgw_attach_subnet_cidrs   = var.spoke_tgw_attach_subnet_cidrs
  enable_nat_gateway        = true # ECS tasks pull images from ECR / write logs through this

  tags = var.tags
}

module "tgw" {
  source = "../modules/tgw"

  name               = var.project
  hub_vpc_id         = data.terraform_remote_state.hub.outputs.hub_vpc_id
  hub_tgw_subnet_ids = data.terraform_remote_state.hub.outputs.hub_tgw_attach_subnet_ids
  hub_route_table_ids = [data.terraform_remote_state.hub.outputs.hub_public_route_table_id]
  hub_cidr_block     = data.terraform_remote_state.hub.outputs.hub_vpc_cidr_block

  spokes = {
    spoke = {
      vpc_id          = module.spoke_vpc.vpc_id
      tgw_subnet_ids  = module.spoke_vpc.tgw_attach_subnet_ids
      route_table_ids = [module.spoke_vpc.private_app_route_table_id]
      cidr_block      = var.spoke_cidr_block
    }
  }

  tags = var.tags
}

resource "aws_ecr_repository" "service_a" {
  name                 = "${var.project}-service-a"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = var.tags
}

resource "aws_ecr_repository" "service_b" {
  name                 = "${var.project}-service-b"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = var.tags
}

module "ecs_cluster" {
  source = "../modules/ecs-cluster"

  name = "${local.name_prefix}-cluster"
  tags = var.tags
}

module "service_a" {
  source = "../modules/ecs-service"

  name                   = "${var.project}-service-a"
  cluster_id             = module.ecs_cluster.cluster_id
  vpc_id                 = module.spoke_vpc.vpc_id
  subnet_ids              = module.spoke_vpc.private_app_subnet_ids
  container_image           = var.service_a_bootstrap_image
  container_port                = 8080
  cpu                              = var.container_cpu
  memory                              = var.container_memory
  desired_count                          = var.desired_count
  target_group_arn                          = data.terraform_remote_state.hub.outputs.target_group_arns["service-a"]
  alb_security_group_id                        = data.terraform_remote_state.hub.outputs.alb_security_group_id
  hub_cidr_block                                  = data.terraform_remote_state.hub.outputs.hub_vpc_cidr_block
  region                                             = var.region

  tags = var.tags
}

module "service_b" {
  source = "../modules/ecs-service"

  name                   = "${var.project}-service-b"
  cluster_id             = module.ecs_cluster.cluster_id
  vpc_id                 = module.spoke_vpc.vpc_id
  subnet_ids              = module.spoke_vpc.private_app_subnet_ids
  container_image           = var.service_b_bootstrap_image
  container_port                = 8080
  cpu                              = var.container_cpu
  memory                              = var.container_memory
  desired_count                          = var.desired_count
  target_group_arn                          = data.terraform_remote_state.hub.outputs.target_group_arns["service-b"]
  alb_security_group_id                        = data.terraform_remote_state.hub.outputs.alb_security_group_id
  hub_cidr_block                                  = data.terraform_remote_state.hub.outputs.hub_vpc_cidr_block
  region                                             = var.region

  tags = var.tags
}
