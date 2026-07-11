terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "hub-spoke-demo-tfstate-629624132734" # replace after running infra/bootstrap
    key            = "spoke/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "hub-spoke-demo-tfstate-lock"
    encrypt        = true
  }
}
