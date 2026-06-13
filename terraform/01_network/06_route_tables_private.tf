#// https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table
#resource "aws_route_table" "wdxxl-virginia-private-rt" {
#  vpc_id = aws_vpc.wdxxl_virginia_vpc.id
#
#  route {
#    cidr_block           = "0.0.0.0/0"
#    network_interface_id = aws_instance.nat.primary_network_interface_id # 02_nat_instances
#  }
#
#  tags = merge(local.tags, { Name = "wdxxl-virginia-private-rt" })
#}
#
#// https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association
#resource "aws_route_table_association" "wdxxl-virginia-private-rta-1a" {
#  subnet_id      = aws_subnet.wdxxl_virginia_private_1a_1.id
#  route_table_id = aws_route_table.wdxxl-virginia-private-rt.id
#}
#
#resource "aws_route_table_association" "wdxxl-virginia-private-rta-1b" {
#  subnet_id      = aws_subnet.wdxxl_virginia_private_1b_1.id
#  route_table_id = aws_route_table.wdxxl-virginia-private-rt.id
#}
