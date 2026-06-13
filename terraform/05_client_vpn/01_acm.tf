# ── ACM Certificates for Client VPN ──────────────────────────────────────────
#
# AWS Client VPN requires two certificates:
#   1. Server certificate — used by the VPN endpoint to prove its identity to clients (TLS handshake)
#   2. Client root CA certificate — used by the server to verify that client certificates are valid
#
# Demo approach: generate self-signed certificates using Terraform tls provider, imported into ACM.
#
# Production approach (recommended replacement):
#   - Server cert: use ACM to request a public certificate (bound to internal domain) or issue via enterprise PKI
#   - Client auth: switch to Auth0 SAML federated authentication (see README),
#     eliminating per-user certificate distribution, unified with existing OIDC identity system

# ── CA (root certificate, used to issue server and client certificates) ───────

resource "tls_private_key" "ca" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem = tls_private_key.ca.private_key_pem

  subject {
    common_name  = "wdxxl-vpn-ca"
    organization = "wdxxl"
  }

  validity_period_hours = 87600 # 10 years; CA certificates have a long lifecycle
  is_ca_certificate     = true

  allowed_uses = [
    "cert_signing",
    "crl_signing",
  ]
}

# ── Server Certificate ────────────────────────────────────────────────────────

resource "tls_private_key" "server" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "server" {
  private_key_pem = tls_private_key.server.private_key_pem

  subject {
    common_name  = "vpn.wdxxl.internal"
    organization = "wdxxl"
  }
}

resource "tls_locally_signed_cert" "server" {
  cert_request_pem   = tls_cert_request.server.cert_request_pem
  ca_private_key_pem = tls_private_key.ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.ca.cert_pem

  validity_period_hours = 8760 # 1 year

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

resource "aws_acm_certificate" "server" {
  private_key       = tls_private_key.server.private_key_pem
  certificate_body  = tls_locally_signed_cert.server.cert_pem
  certificate_chain = tls_self_signed_cert.ca.cert_pem

  tags = merge(local.tags, { Name = "wdxxl-vpn-server-cert" })
}

# ── Client Root CA Certificate ────────────────────────────────────────────────
# Note: ACM only needs the CA cert imported (not individual client certificates).
# Actual user client certificates are issued locally using the CA private key and distributed to each user.
# The private key (tls_private_key.ca.private_key_pem) must be stored securely and must not appear in tfstate plaintext.
# In production, use AWS Secrets Manager or Vault to store the CA private key.

resource "aws_acm_certificate" "client_ca" {
  private_key       = tls_private_key.ca.private_key_pem
  certificate_body  = tls_self_signed_cert.ca.cert_pem

  tags = merge(local.tags, { Name = "wdxxl-vpn-client-ca-cert" })
}

# ── Output: CA cert PEM (used locally to issue client certificates for new users) ───────
output "ca_cert_pem" {
  value     = tls_self_signed_cert.ca.cert_pem
  sensitive = false
}

output "ca_private_key_pem" {
  description = "CA private key (sensitive) — used when issuing client certificates locally; keep secure"
  value       = tls_private_key.ca.private_key_pem
  sensitive   = true
}
