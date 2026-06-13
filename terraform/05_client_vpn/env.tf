terraform {
  required_version = ">= 1.11.4" # CHANGE_ME 2025Q3
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.4.0" # CHANGE_ME 2025Q3
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  backend "s3" {
    region = "us-east-1"
    bucket = "wdxxl-tf-virginia-infra"
    key    = "infrastructure/05_client_vpn/terraform.tfstate"
  }
}

provider "aws" {
  region = "us-east-1"
}
