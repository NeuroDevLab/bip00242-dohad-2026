terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
  # Use estados remotos, salvos no S3
  backend "s3" {
  }
}

provider "aws" {
}
