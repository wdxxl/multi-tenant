# https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet
resource "aws_subnet" "wdxxl_virginia_private_1a_1" {
  vpc_id            = aws_vpc.wdxxl_virginia_vpc.id
  availability_zone = "us-east-1a"
  cidr_block        = "26.119.128.0/20"
  tags              = merge(local.tags, { Name = "wdxxl_virginia_private_1a_1" })
}

resource "aws_subnet" "wdxxl_virginia_private_1b_1" {
  vpc_id            = aws_vpc.wdxxl_virginia_vpc.id
  availability_zone = "us-east-1b"
  cidr_block        = "26.119.144.0/20"
  tags              = merge(local.tags, { Name = "wdxxl_virginia_private_1b_1" })
}
