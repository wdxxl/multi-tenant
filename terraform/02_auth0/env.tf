terraform {
  required_version = ">= 1.11.4" # CHANGE_ME 2025Q3
  required_providers {
    auth0 = {
      source  = "auth0/auth0"
      version = "~> 1.47"
    }
  }

  backend "s3" {
    region = "us-east-1"
    bucket = "wdxxl-tf-virginia-infra" # manually created
    key    = "infrastructure/02_auth0/terraform.tfstate"
  }
}