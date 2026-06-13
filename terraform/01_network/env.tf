terraform {
  required_version = ">= 1.11.4" # CHANGE_ME 2025Q3
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.4.0" # CHANGE_ME 2025Q3
    }
    random = {
      source  = "hashicorp/random"
      version = "3.6.0" # CHANGE_ME 2025Q3
    }
  }

  backend "s3" {
    region = "us-east-1"
    bucket = "wdxxl-tf-virginia-infra" # manually created
    key    = "infrastructure/01_networks/terraform.tfstate"
  }
}