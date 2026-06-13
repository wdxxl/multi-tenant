#resource "aws_security_group" "nat_sg" {
#  vpc_id      = aws_vpc.wdxxl_virginia_vpc.id // wdxxl-virginia-vpc vpc-08ea822b842da287c 26.119.0.0/16
#  name_prefix = "nat_sg-"
#  tags        = merge(local.tags, { Name = "nat_sg" })
#}
#
### for ssh
#resource "aws_security_group_rule" "nat_sg_ingress_rule_22" {
#  type              = "ingress"
#  from_port         = 22
#  to_port           = 22
#  cidr_blocks       = ["0.0.0.0/0"]
#  protocol          = "TCP"
#  security_group_id = aws_security_group.nat_sg.id
#}
#
### for internal vpc access public
#resource "aws_security_group_rule" "nat_sg_ingress_rule_private" {
#  type              = "ingress"
#  from_port         = 0
#  to_port           = 0
#  cidr_blocks       = ["26.119.128.0/20", "26.119.144.0/20"]
#  protocol          = "-1"
#  security_group_id = aws_security_group.nat_sg.id
#}
#
#resource "aws_security_group_rule" "nat_sg_egress_rule_all" {
#  type              = "egress"
#  from_port         = 0
#  to_port           = 0
#  cidr_blocks       = ["0.0.0.0/0"]
#  protocol          = "-1"
#  security_group_id = aws_security_group.nat_sg.id
#}
