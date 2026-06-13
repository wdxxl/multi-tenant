resource "aws_security_group" "eks_sg" {
  vpc_id      = aws_vpc.wdxxl_virginia_vpc.id // wdxxl-virginia-vpc vpc-08ea822b842da287c 26.119.0.0/16
  name_prefix = "eks_sg-"
  tags        = merge(local.tags, { Name = "eks_sg" })
}

resource "aws_security_group_rule" "eks_sg_ingress_rule_22" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  cidr_blocks       = ["0.0.0.0/0"]
  protocol          = "-1"
  security_group_id = aws_security_group.eks_sg.id
}

resource "aws_security_group_rule" "eks_sg_egress_rule_all" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  cidr_blocks       = ["0.0.0.0/0"]
  protocol          = "-1"
  security_group_id = aws_security_group.eks_sg.id
}
#
#resource "aws_instance" "test" {
#  ami                    = "ami-024cf76afbc833688"
#  instance_type          = "t3a.nano"
#  key_name               = "wdxxl-virginia-internal-20260417" # app
#  subnet_id              = "subnet-01a7a49b2d28e214b"         # us-east-1b: { id: subnet-01a7a49b2d28e214b }
#  vpc_security_group_ids = [aws_security_group.eks_sg.id]
#
#  tags = merge(local.tags, { Name = "test" })
#}
