output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets (empty list if create_public_subnets = false)."
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "IDs of the private application subnets."
  value       = aws_subnet.private_app[*].id
}

output "tgw_attach_subnet_ids" {
  description = "IDs of the dedicated Transit Gateway attachment subnets."
  value       = aws_subnet.tgw_attach[*].id
}

output "private_app_route_table_id" {
  description = "ID of the private application route table (used to add TGW routes from the parent stack)."
  value       = length(aws_route_table.private_app) > 0 ? aws_route_table.private_app[0].id : null
}

output "public_route_table_id" {
  description = "ID of the public route table, if created (used to add TGW routes from the Hub)."
  value       = length(aws_route_table.public) > 0 ? aws_route_table.public[0].id : null
}

output "tgw_attach_route_table_id" {
  description = "ID of the TGW attachment subnets' route table."
  value       = aws_route_table.tgw_attach.id
}

output "nat_gateway_enabled" {
  description = "Whether a NAT Gateway was provisioned for this VPC."
  value       = var.enable_nat_gateway && var.create_public_subnets
}
