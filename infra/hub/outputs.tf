output "hub_vpc_id" {
  value = module.hub_vpc.vpc_id
}

output "hub_vpc_cidr_block" {
  value = module.hub_vpc.vpc_cidr_block
}

output "hub_public_subnet_ids" {
  value = module.hub_vpc.public_subnet_ids
}

output "hub_public_route_table_id" {
  value = module.hub_vpc.public_route_table_id
}

output "hub_tgw_attach_subnet_ids" {
  value = module.hub_vpc.tgw_attach_subnet_ids
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "alb_security_group_id" {
  value = module.alb.alb_security_group_id
}

output "target_group_arns" {
  value = module.alb.target_group_arns
}

output "gha_terraform_role_arn" {
  value = module.iam_oidc.terraform_role_arn
}

output "gha_deploy_role_arn" {
  value = module.iam_oidc.deploy_role_arn
}
