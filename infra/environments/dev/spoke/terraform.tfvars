region      = "us-east-1"
project     = "platform"
environment = "dev"

spoke_cidr_block                  = "10.1.0.0/16"
azs                                  = ["us-east-1a", "us-east-1b"]
private_app_subnet_cidrs               = ["10.1.0.0/24", "10.1.1.0/24"]
spoke_tgw_attach_subnet_cidrs             = ["10.1.10.0/28", "10.1.10.16/28"]

# Egress design: PrivateLink-only by default (no NAT). Set true to enable a
# NAT Gateway instead/in addition if a workload needs generic internet access.
enable_nat_gateway = false

enable_secretsmanager_endpoint = false
enable_ssm_endpoint              = false

container_cpu     = 256
container_memory  = 512
desired_count       = 2
enable_autoscaling    = false

service_a_bootstrap_image = "public.ecr.aws/nginx/nginx:latest"
service_b_bootstrap_image = "public.ecr.aws/nginx/nginx:latest"

# Must match the bucket created by infra/bootstrap.
hub_state_bucket = "hub-spoke-ecs-demo-tfstate-629624132734"
hub_state_key      = "env/dev/hub/terraform.tfstate"

tags = {
  Project     = "hub-spoke-ecs-demo"
  Environment = "dev"
  ManagedBy   = "terraform"
  Owner       = "arun"
  CostCenter  = "interview-assignment"
}
