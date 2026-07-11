variable "name" {
  description = "Service name. Used for the task def, service, log group, and IAM role names."
  type        = string
}

variable "cluster_id" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the ECS tasks."
  type        = list(string)
}

variable "container_image" {
  description = "Full image URI. Overwritten by the deploy workflow on each release."
  type        = string
}

variable "container_port" {
  type    = number
  default = 80
}

variable "cpu" {
  type    = number
  default = 256
}

variable "memory" {
  type    = number
  default = 512
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "target_group_arn" {
  type = string
}

variable "alb_security_group_id" {
  description = "Kept for reference/documentation — enforcement is via hub_cidr_block since SG references don't work across the TGW boundary."
  type        = string
}

variable "hub_cidr_block" {
  description = "CIDR of the Hub VPC — the task security group only allows inbound from here (i.e. the ALB, reached via TGW)."
  type        = string
}

variable "log_retention_days" {
  type    = number
  default = 14
}

variable "region" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
