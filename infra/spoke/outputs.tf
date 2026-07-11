output "spoke_vpc_id" {
  value = module.spoke_vpc.vpc_id
}

output "ecs_cluster_name" {
  value = module.ecs_cluster.cluster_name
}

output "service_a_name" {
  value = module.service_a.service_name
}

output "service_b_name" {
  value = module.service_b.service_name
}

output "ecr_service_a_url" {
  value = aws_ecr_repository.service_a.repository_url
}

output "ecr_service_b_url" {
  value = aws_ecr_repository.service_b.repository_url
}

output "transit_gateway_id" {
  value = module.tgw.transit_gateway_id
}
