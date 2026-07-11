region  = "ap-south-1"
project = "platform"

spoke_cidr_block              = "10.1.0.0/16"
azs                           = ["ap-south-1a", "ap-south-1b"]
spoke_public_subnet_cidrs     = ["10.1.0.0/24", "10.1.1.0/24"]
private_app_subnet_cidrs      = ["10.1.2.0/24", "10.1.3.0/24"]
spoke_tgw_attach_subnet_cidrs = ["10.1.10.0/28", "10.1.10.16/28"]

container_cpu    = 256
container_memory = 512
desired_count    = 2

service_a_bootstrap_image = "public.ecr.aws/nginx/nginx:latest"
service_b_bootstrap_image = "public.ecr.aws/nginx/nginx:latest"

# Must match the bucket created by infra/bootstrap.
hub_state_bucket = "hub-spoke-demo-tfstate-629624132734"

tags = {
  Project     = "hub-spoke-demo"
  Environment = "dev"
  ManagedBy   = "terraform"
}

#testing