variable "name" {
  description = "Name prefix for the ALB and related resources."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID the ALB will be deployed into (the Hub VPC)."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs (at least 2, different AZs) for the ALB."
  type        = list(string)
  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "At least 2 public subnets (different AZs) are required for ALB high availability."
  }
}

variable "internal" {
  description = "Whether the ALB is internal. False = internet-facing (the intended hub entrypoint)."
  type        = bool
  default     = false
}

variable "enable_https" {
  description = "Whether to create an HTTPS (443) listener. Requires certificate_arn. Defaults to false (HTTP only) since this exercise has no domain/ACM cert provisioned."
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener. Required if enable_https = true."
  type        = string
  default     = ""
}

variable "enable_access_logs" {
  description = "Whether to enable ALB access logs to S3."
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "S3 bucket name for ALB access logs. Required if enable_access_logs = true."
  type        = string
  default     = ""
}

# ---- Path-based routing targets ----
# Map keyed by service name -> routing + target group configuration.
# Target group target_type is always "ip" — required to register targets that
# live in the Spoke VPC and are reached over the Transit Gateway.
variable "services" {
  description = <<-EOT
    Map of service_name -> { path_pattern, container_port, health_check_path, priority }.
    Example:
      {
        service-a = { path_pattern = "/service-a*", container_port = 80, health_check_path = "/service-a/", priority = 10 }
        service-b = { path_pattern = "/service-b*", container_port = 80, health_check_path = "/service-b/", priority = 20 }
      }
  EOT
  type = map(object({
    path_pattern       = string
    container_port     = number
    health_check_path  = string
    priority            = number
  }))
}

variable "vpc_cidr_for_targets" {
  description = "CIDR block that ALB target-group IP targets live in (the Spoke VPC CIDR). Used only for documentation/validation purposes at the module boundary."
  type        = string
}

variable "tags" {
  description = "Common tags applied to all resources in this module."
  type        = map(string)
  default     = {}
}
