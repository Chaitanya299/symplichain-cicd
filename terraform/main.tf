# Terraform — AWS Provider + Remote State Backend
# All infra is defined here. Remote state stored in S3 so the whole team shares it.

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state — prevents two people running apply simultaneously
  backend "s3" {
    bucket         = "symplichain-terraform-state"
    key            = "symplichain/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "symplichain-terraform-locks"  # prevents concurrent applies
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
}
