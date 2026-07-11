variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "platform"
}

variable "spoke_cidr_block" {
  type    = string
  default = "10.1.0.0/16"
}

variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "spoke_public_subnet_cidrs" {
  description = "Public subnets to host the NAT Gateway."
  type        = list(string)
  default     = ["10.1.0.0/24", "10.1.1.0/24"]
}

variable "private_app_subnet_cidrs" {
  description = "Private subnets for the ECS tasks."
  type        = list(string)
  default     = ["10.1.2.0/24", "10.1.3.0/24"]
}

variable "spoke_tgw_attach_subnet_cidrs" {
  type    = list(string)
  default = ["10.1.10.0/28", "10.1.10.16/28"]
}

variable "container_cpu" {
  type    = number
  default = 256
}

variable "container_memory" {
  type    = number
  default = 512
}

variable "desired_count" {
  type    = number
  default = 2
}

# Bootstrap image so the first apply has something valid to run — the
# deploy pipeline overwrites this on every release.
variable "service_a_bootstrap_image" {
  type    = string
  default = "public.ecr.aws/nginx/nginx:latest"
}

variable "service_b_bootstrap_image" {
  type    = string
  default = "public.ecr.aws/nginx/nginx:latest"
}

variable "hub_state_bucket" {
  description = "Same bucket as this stack's own backend, different state key."
  type        = string
}

variable "tags" {
  type = map(string)
  default = {
    Project     = "hub-spoke-demo"
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}
