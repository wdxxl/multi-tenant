# https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway
resource "aws_internet_gateway" "wdxxl-virginia-igw" {
  vpc_id = aws_vpc.wdxxl_virginia_vpc.id
  tags   = merge(local.tags, { Name = "wdxxl-virginia-igw" })
}
