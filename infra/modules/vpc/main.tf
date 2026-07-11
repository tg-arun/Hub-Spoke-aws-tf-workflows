# Generic VPC module, reused for both Hub and Spoke with different variables.

# tfsec:ignore:aws-ec2-require-vpc-flow-logs-for-all-vpcs -- worth adding for real prod use,
# skipped here to stay in scope for this exercise

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, {
    Name = var.name
  })
}

# ---------------- Public subnets (Hub only) ----------------

resource "aws_internet_gateway" "this" {
  count  = var.create_public_subnets ? 1 : 0
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-igw"
  })
}

resource "aws_subnet" "public" {
  count                   = var.create_public_subnets ? length(var.public_subnet_cidrs) : 0
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(var.tags, {
    Name = "${var.name}-public-${var.azs[count.index]}"
    Tier = "public"
  })
}

resource "aws_route_table" "public" {
  count  = var.create_public_subnets ? 1 : 0
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-public-rt"
  })
}

resource "aws_route" "public_internet" {
  count                  = var.create_public_subnets ? 1 : 0
  route_table_id         = aws_route_table.public[0].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this[0].id
}

resource "aws_route_table_association" "public" {
  count          = var.create_public_subnets ? length(aws_subnet.public) : 0
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public[0].id
}

# ---------------- Private application subnets (ECS tasks / endpoints) ----------------

resource "aws_subnet" "private_app" {
  count             = length(var.private_app_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_app_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name}-app-${var.azs[count.index]}"
    Tier = "private-app"
  })
}

resource "aws_route_table" "private_app" {
  count  = length(var.private_app_subnet_cidrs) > 0 ? 1 : 0
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-app-rt"
  })
}

resource "aws_route_table_association" "private_app" {
  count          = length(aws_subnet.private_app)
  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private_app[0].id
}

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway && var.create_public_subnets ? 1 : 0
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.name}-nat-eip"
  })
}

resource "aws_nat_gateway" "this" {
  count         = var.enable_nat_gateway && var.create_public_subnets ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(var.tags, {
    Name = "${var.name}-nat"
  })
}

resource "aws_route" "private_app_nat" {
  count                  = var.enable_nat_gateway && var.create_public_subnets ? 1 : 0
  route_table_id         = aws_route_table.private_app[0].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[0].id
}

# ---------------- TGW attachment subnets ----------------
# Kept separate from the app/public subnets, per AWS's recommendation for
# Transit Gateway attachments.

resource "aws_subnet" "tgw_attach" {
  count             = length(var.tgw_attach_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.tgw_attach_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name}-tgw-attach-${var.azs[count.index]}"
    Tier = "tgw-attach"
  })
}

resource "aws_route_table" "tgw_attach" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-tgw-attach-rt"
  })
}

resource "aws_route_table_association" "tgw_attach" {
  count          = length(aws_subnet.tgw_attach)
  subnet_id      = aws_subnet.tgw_attach[count.index].id
  route_table_id = aws_route_table.tgw_attach.id
}
