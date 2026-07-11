variable "name" {
  description = "Name prefix for all resources created by this module (e.g. platform-dev-hub)."
  type        = string
}

variable "cidr_block" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "azs" {
  description = "List of Availability Zones to spread subnets across. Must have at least 2 for HA."
  type        = list(string)
  validation {
    condition     = length(var.azs) >= 2
    error_message = "At least 2 AZs are required for high availability."
  }
}

variable "create_public_subnets" {
  description = "Whether to create public subnets + an Internet Gateway (true for Hub, false for Spoke)."
  type        = bool
  default     = false
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets, one per AZ. Required if create_public_subnets = true."
  type        = list(string)
  default     = []
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private application subnets (ECS tasks, endpoints live here), one per AZ."
  type        = list(string)
  default     = []
}

variable "tgw_attach_subnet_cidrs" {
  description = "CIDR blocks for dedicated Transit Gateway attachment subnets, one per AZ."
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Whether to provision a NAT Gateway for private subnet egress. Default false: this design uses VPC Endpoints (PrivateLink) instead of NAT for Spoke egress. Set true only if workloads need generic internet access (e.g. pulling from public APIs/registries outside AWS)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Common tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
