terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Bucket/table names come from infra/bootstrap outputs. Update the bucket
  # name below only if you changed `project` in infra/bootstrap/main.tf.
  backend "s3" {
    bucket         = "hub-spoke-ecs-demo-tfstate-629624132734" # replace ACCOUNT_ID after running bootstrap
    key            = "env/dev/hub/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "hub-spoke-ecs-demo-tfstate-lock"
    encrypt        = true
  }
}
