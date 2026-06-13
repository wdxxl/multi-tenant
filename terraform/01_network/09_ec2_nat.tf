##// Look up NAT AMI amzn-ami-vpc-nat [ami-024cf76afbc833688 amzn-ami-vpc-nat-2018.03.0.20230807.0-x86_64-ebs]
#resource "aws_instance" "nat" {
#  ami           = "ami-024cf76afbc833688"
#  instance_type = "t3a.nano"
#  key_name      = "wdxxl-virginia-nat-instance-20260417" # manually created first
#  subnet_id     = "subnet-0006b90a0e587b1e7"             // public-wdxxl-virginia-1a-1 subnet-0006b90a0e587b1e7 26.119.0.0/24
#
#  vpc_security_group_ids = [aws_security_group.nat_sg.id]
#  source_dest_check      = false # Must be disabled for NAT instance, otherwise AWS drops forwarded packets
#
#  # Enable IP forwarding and configure NAT (iptables masquerade)
#  user_data = <<-EOF
#    #!/bin/bash
#    sysctl -w net.ipv4.ip_forward=1
#    echo "net.ipv4.ip_forward = 1" >> /etc/sysctl.conf
#
#    # Get primary network interface name (usually eth0 or ens5)
#    IFACE=$(ip route get 8.8.8.8 | awk '{print $5; exit}')
#
#    yum install -y iptables-services
#    iptables -t nat -A POSTROUTING -o $IFACE -j MASQUERADE
#    service iptables save
#    systemctl enable iptables
#    systemctl start iptables
#  EOF
#
#  tags = merge(local.tags, { Name = "nat" })
#}
#
#resource "aws_eip_association" "nat_eip_assoc" {
#  instance_id   = aws_instance.nat.id
#  allocation_id = aws_eip.nat_eip.id
#}
