variable "name" {
  description = "Name prefix for the Transit Gateway and its route table."
  type        = string
}

variable "amazon_side_asn" {
  description = "Private ASN for the Amazon side of the Transit Gateway."
  type        = number
  default     = 64512
}

# ---- Hub attachment ----
variable "hub_vpc_id" {
  description = "VPC ID of the Hub."
  type        = string
}

variable "hub_tgw_subnet_ids" {
  description = "Dedicated TGW-attachment subnet IDs in the Hub VPC."
  type        = list(string)
}

variable "hub_route_table_ids" {
  description = "Hub VPC route table IDs (public + private-app) that need a route to the Spoke CIDR via the TGW."
  type        = list(string)
}

variable "hub_cidr_block" {
  description = "CIDR block of the Hub VPC (used for the Spoke's route back to the Hub)."
  type        = string
}

# ---- Spoke attachment(s) ----
# Modeled as a map so additional spokes can be added later without changing the module.
variable "spokes" {
  description = <<-EOT
    Map of spoke definitions, keyed by spoke name. Each spoke gets its own TGW VPC attachment,
    its own TGW route table association, and routes are propagated bidirectionally with the Hub.
    Example:
      {
        spoke = {
          vpc_id              = "vpc-xxxx"
          tgw_subnet_ids      = ["subnet-a", "subnet-b"]
          route_table_ids     = ["rtb-xxxx"]
          cidr_block          = "10.1.0.0/16"
        }
      }
  EOT
  type = map(object({
    vpc_id          = string
    tgw_subnet_ids  = list(string)
    route_table_ids = list(string)
    cidr_block      = string
  }))
}

variable "tags" {
  description = "Common tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
