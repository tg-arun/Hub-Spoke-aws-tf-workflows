output "transit_gateway_id" {
  description = "ID of the Transit Gateway."
  value       = aws_ec2_transit_gateway.this.id
}

output "transit_gateway_route_table_id" {
  description = "ID of the shared TGW route table."
  value       = aws_ec2_transit_gateway_route_table.this.id
}

output "hub_attachment_id" {
  description = "ID of the Hub's TGW VPC attachment."
  value       = aws_ec2_transit_gateway_vpc_attachment.hub.id
}

output "spoke_attachment_ids" {
  description = "Map of spoke name -> TGW VPC attachment ID."
  value       = { for k, v in aws_ec2_transit_gateway_vpc_attachment.spoke : k => v.id }
}
