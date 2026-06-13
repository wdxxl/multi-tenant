# ── AWS Client VPN Endpoint ───────────────────────────────────────────────────
#
# References the VPC and subnets created by 01_network (via data source cross-state reference)

data "aws_vpc" "main" {
  cidr_block = local.vpc_cidr
}

data "aws_subnet" "private_1a" {
  cidr_block = local.private_subnet_1a
}

data "aws_subnet" "private_1b" {
  cidr_block = local.private_subnet_1b
}

# ── Security Group: controls which VPC resources can be accessed by VPN clients ────────

resource "aws_security_group" "client_vpn" {
  name        = "wdxxl-client-vpn-sg"
  description = "Security group for Client VPN endpoint"
  vpc_id      = data.aws_vpc.main.id

  # VPN clients can access all resources within VPC (coarse-grained)
  # In production, can be narrowed further: allow only EKS node ports and Internal NLB ports
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [local.vpc_cidr]
    description = "Allow VPN clients to reach VPC resources"
  }

  tags = merge(local.tags, { Name = "wdxxl-client-vpn-sg" })
}

# ── Client VPN Endpoint ───────────────────────────────────────────────────────

resource "aws_ec2_client_vpn_endpoint" "main" {
  description            = "wdxxl corporate VPN — EKS internal service access"
  server_certificate_arn = aws_acm_certificate.server.arn

  # Address pool assigned to VPN clients (does not overlap with VPC CIDR)
  client_cidr_block = local.vpn_client_cidr

  # Mutual certificate authentication (Demo)
  # Production replacement: change to saml-based federated auth (integrated with Auth0)
  authentication_options {
    type                       = "certificate-authentication"
    root_certificate_chain_arn = aws_acm_certificate.client_ca.arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.vpn_logs.name
    cloudwatch_log_stream = aws_cloudwatch_log_stream.vpn_logs.name
  }

  # Split-tunnel: only routes VPC CIDR traffic through VPN, other traffic uses local network
  # Benefit: user browsing is unaffected, VPN bandwidth load is reduced
  split_tunnel = true

  # DNS server: points to VPC DNS (allows VPN users to resolve EKS internal DNS names)
  dns_servers = [
    cidrhost(local.vpc_cidr, 2) # VPC DNS = the 2nd IP of the VPC CIDR (AWS convention)
  ]

  security_group_ids = [aws_security_group.client_vpn.id]
  vpc_id             = data.aws_vpc.main.id

  tags = merge(local.tags, { Name = "wdxxl-client-vpn" })
}

# ── Associate with private subnets (multi-AZ ensures high availability of VPN itself) ──

resource "aws_ec2_client_vpn_network_association" "private_1a" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  subnet_id              = data.aws_subnet.private_1a.id
}

resource "aws_ec2_client_vpn_network_association" "private_1b" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  subnet_id              = data.aws_subnet.private_1b.id
}

# ── Route: directs VPC CIDR traffic to the VPN-associated subnet ─────────────

resource "aws_ec2_client_vpn_route" "vpc_1a" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  destination_cidr_block = local.vpc_cidr
  target_vpc_subnet_id   = data.aws_subnet.private_1a.id

  depends_on = [aws_ec2_client_vpn_network_association.private_1a]
}

# ── Authorization rules: controls which destination CIDRs VPN users can access ──────────
#
# Design:
#   - All VPN users can access the entire VPC (including Internal NLB, EKS APIServer)
#   - In production, can be refined: authorize payment CIDR / developer CIDR per AD group
#     e.g., payment-team can only access Internal NLB of payment; developer-team cannot access it

resource "aws_ec2_client_vpn_authorization_rule" "vpc_access" {
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.main.id
  target_network_cidr    = local.vpc_cidr

  # authorize_all_groups = true: all authenticated VPN users can access VPC
  # Production replacement: set to false, use access_group_id for fine-grained control per AD group
  authorize_all_groups = true

  description = "Allow all authenticated VPN users to access VPC"
}

# ── CloudWatch Logs (VPN connection audit) ────────────────────────────────────

resource "aws_cloudwatch_log_group" "vpn_logs" {
  name              = "/aws/client-vpn/wdxxl"
  retention_in_days = 30
  tags              = merge(local.tags, { Name = "wdxxl-client-vpn-logs" })
}

resource "aws_cloudwatch_log_stream" "vpn_logs" {
  name           = "connections"
  log_group_name = aws_cloudwatch_log_group.vpn_logs.name
}

# ── Outputs ───────────────────────────────────────────────────────────────────

output "vpn_endpoint_id" {
  description = "Client VPN Endpoint ID (used for downloading .ovpn configuration file)"
  value       = aws_ec2_client_vpn_endpoint.main.id
}

output "vpn_endpoint_dns" {
  description = "VPN endpoint DNS (written to the remote field of the client .ovpn file)"
  value       = aws_ec2_client_vpn_endpoint.main.dns_name
}
