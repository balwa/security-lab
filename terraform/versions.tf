terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # State is deliberately local: each student owns one lab in one account.
  backend "local" {}
}

# Credentials come from ~/.aws/credentials (Learner Lab "AWS Details"),
# including the session token. Never put them in .tf or .tfvars files.
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project = "security-lab"
    }
  }
}
