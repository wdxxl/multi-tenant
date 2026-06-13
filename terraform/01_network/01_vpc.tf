# https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc
resource "aws_vpc" "wdxxl_virginia_vpc" {
  cidr_block       = "26.119.0.0/16"
  instance_tenancy = "default"
  tags             = merge(local.tags, { Name = "wdxxl-virginia-vpc" })
}
