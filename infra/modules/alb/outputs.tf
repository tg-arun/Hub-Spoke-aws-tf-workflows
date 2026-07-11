output "alb_arn" {
  description = "ARN of the ALB."
  value       = aws_lb.this.arn
}

output "alb_dns_name" {
  description = "Public DNS name of the ALB (use this to curl /service-a, /service-b)."
  value       = aws_lb.this.dns_name
}

output "alb_security_group_id" {
  description = "Security group ID attached to the ALB — Spoke task security groups should allow ingress from this SG's associated CIDR / via the ALB egress rule."
  value       = aws_security_group.alb.id
}

output "target_group_arns" {
  description = "Map of service_name -> target group ARN. Consumed by the ecs-service module to register ECS services."
  value       = { for k, v in aws_lb_target_group.this : k => v.arn }
}

output "listener_http_arn" {
  description = "ARN of the HTTP listener."
  value       = aws_lb_listener.http.arn
}
