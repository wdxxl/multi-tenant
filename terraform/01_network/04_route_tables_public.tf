// https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table
resource "aws_route_table" "wdxxl-virginia-rt" {
  vpc_id = aws_vpc.wdxxl_virginia_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.wdxxl-virginia-igw.id
  }

  tags = merge(local.tags, { Name = "wdxxl-virginia-public-rt" })
}

# // https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
resource "aws_route_table_association" "wdxxl-virginia-public-rta-1a" {
  subnet_id      = aws_subnet.public-wdxxl-virginia-1a-1.id
  route_table_id = aws_route_table.wdxxl-virginia-rt.id
}
