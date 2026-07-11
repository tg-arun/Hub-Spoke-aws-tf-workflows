# One TGW, one shared route table, one Hub attachment, and a map of spoke
# attachments (so adding another spoke later is just a new map entry).

resource "aws_ec2_transit_gateway" "this" {
  description                     = "${var.name} hub-spoke transit gateway"
  amazon_side_asn                 = var.amazon_side_asn
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"

  tags = merge(var.tags, {
    Name = "${var.name}-tgw"
  })
}

resource "aws_ec2_transit_gateway_route_table" "this" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-tgw-rt"
  })
}

# ---------------- Hub attachment ----------------

resource "aws_ec2_transit_gateway_vpc_attachment" "hub" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = var.hub_vpc_id
  subnet_ids         = var.hub_tgw_subnet_ids

  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = merge(var.tags, {
    Name = "${var.name}-hub-attachment"
  })
}

resource "aws_ec2_transit_gateway_route_table_association" "hub" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.hub.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "hub" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.hub.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this.id
}

# Routes in the Hub's own VPC route tables pointing spoke CIDRs at the TGW.
# Routes in the Hub's own VPC route tables pointing spoke CIDRs at the TGW.
# Routes in the Hub's own VPC route tables pointing spoke CIDRs at the TGW.
resource "aws_route" "hub_to_spoke" {
  for_each = {
    for pair in flatten([
      for spoke_name, spoke in var.spokes : [
        for idx, rt_id in var.hub_route_table_ids : {
          key        = "${spoke_name}-${idx}"
          rt_id      = rt_id
          cidr_block = spoke.cidr_block
        }
      ]
    ]) : pair.key => pair
  }

  route_table_id         = each.value.rt_id
  destination_cidr_block = each.value.cidr_block
  transit_gateway_id     = aws_ec2_transit_gateway.this.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.hub]
}

# ---------------- Spoke attachment(s) ----------------

resource "aws_ec2_transit_gateway_vpc_attachment" "spoke" {
  for_each = var.spokes

  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = each.value.vpc_id
  subnet_ids         = each.value.tgw_subnet_ids

  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = merge(var.tags, {
    Name = "${var.name}-${each.key}-attachment"
  })
}

resource "aws_ec2_transit_gateway_route_table_association" "spoke" {
  for_each = var.spokes

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "spoke" {
  for_each = var.spokes

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this.id
}

# Routes in each Spoke's VPC route table(s) pointing the Hub CIDR at the TGW
# (this is what lets the Hub ALB reach ECS task IPs registered in the Spoke).
# Routes in each Spoke's VPC route table(s) pointing the Hub CIDR at the TGW
# (this is what lets the Hub ALB reach ECS task IPs registered in the Spoke).
resource "aws_route" "spoke_to_hub" {
  for_each = {
    for pair in flatten([
      for spoke_name, spoke in var.spokes : [
        for idx, rt_id in spoke.route_table_ids : {
          key   = "${spoke_name}-${idx}"
          rt_id = rt_id
        }
      ]
    ]) : pair.key => pair
  }

  route_table_id         = each.value.rt_id
  destination_cidr_block = var.hub_cidr_block
  transit_gateway_id     = aws_ec2_transit_gateway.this.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.spoke]
}

