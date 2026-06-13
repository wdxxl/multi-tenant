#resource "aws_eip" "nat_eip" {
#  tags = merge(local.tags, { Name = "nat_eip" })
#}