# virginia have 6 AZ
resource "aws_subnet" "public-wdxxl-virginia-1a-1" {
  vpc_id            = aws_vpc.wdxxl_virginia_vpc.id
  availability_zone = "us-east-1a"
  cidr_block        = "26.119.0.0/24"
  tags              = merge(local.tags, { Name = "public-wdxxl-virginia-1a-1" })
}
