locals {
  tags = {
    Description = "Created by Terraform"
  }

  # VPC / subnet info (consistent with 01_network, referenced via data source)
  vpc_cidr            = "26.119.0.0/16"
  private_subnet_1a   = "26.119.128.0/20"
  private_subnet_1b   = "26.119.144.0/20"

  # VPN client address pool: must not overlap with VPC CIDR; /22 provides up to 1022 concurrent connections
  vpn_client_cidr     = "172.16.0.0/22"
}
