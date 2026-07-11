terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "hub-spoke-ecs-demo-tfstate-629624132734" # replace ACCOUNT_ID after running bootstrap
    key            = "env/dev/spoke/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "hub-spoke-ecs-demo-tfstate-lock"
    encrypt        = true
  }
}
