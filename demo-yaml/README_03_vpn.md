# Internal / Corporate VPN Access Solution

**Requirement source:** The cluster may also run internal services (not exposed to the Internet).
How would you make services available to the corporate network/VPN?

---

## 1. Architecture Design

```
Corporate users (office network / remote work)
        |
        | AWS Client VPN (TLS certificate authentication)
        v
┌─────────────────────────────────────────────────────────┐
│  VPC  26.119.0.0/16                                     │
│                                                         │
│  Client VPN Endpoint                                    │
│  Client address pool: 172.16.0.0/22 (no overlap with VPC) │
│  Split-tunnel: ON (only VPC traffic goes through VPN)   │
│                                                         │
│  ┌──────────────────┐   ┌──────────────────────────┐   │
│  │ Private Subnet 1a│   │ Private Subnet 1b        │   │
│  │ 26.119.128.0/20  │   │ 26.119.144.0/20          │   │
│  │                  │   │                          │   │
│  │  Internal NLB ◄──┼───┼── Internal NLB (Multi-AZ)│   │
│  │  payment-internal│   │                          │   │
│  └────────┬─────────┘   └──────────────────────────┘   │
│           │                                             │
│           ▼                                             │
│      payment pods (port 5000)                           │
└─────────────────────────────────────────────────────────┘
```

**Key design decisions:**

| Decision | Choice | Reason |
|---|---|---|
| VPN type | AWS Client VPN | Managed service, no need to run your own OpenVPN server; integrates with AWS IAM/AD |
| NLB scheme | `internal` | NLB only gets a private IP; no public routing; service is inaccessible from the internet |
| Split-tunnel | Enabled | Only VPC CIDR traffic goes through VPN; user browsing is unaffected; saves bandwidth |
| Authentication | Certificate (Demo) / Auth0 SAML (Production) | Unified with existing Auth0 OIDC identity system |
| NetworkPolicy | Allow private subnet CIDR | NLB traffic source IP is VPC subnet node IP; must use ipBlock to allow it |

---

## 2. Component Details

### K8s side (`10_internal_ingress.yaml`)

**Internal NLB Service**
```yaml
annotations:
  service.beta.kubernetes.io/aws-load-balancer-scheme: "internal"
```
This annotation is the key: it tells the AWS Load Balancer Controller to create an **internal NLB**
instead of the default public NLB. The NLB is deployed in private subnets and is only accessible within the VPC (including VPN users).

**NetworkPolicy ipBlock**
```yaml
- ipBlock:
    cidr: 26.119.128.0/20   # Private subnet 1a
- ipBlock:
    cidr: 26.119.144.0/20   # Private subnet 1b
```
When NLB forwards traffic, the source IP seen by the pod is the IP of the subnet where the NLB node resides —
it is outside the K8s pod network, so `podSelector` cannot be used; `ipBlock` must be used.

### Terraform side (`terraform/05_client_vpn/`)

| File | Content |
|---|---|
| `env.tf` | Provider + S3 backend |
| `locals.tf` | VPC CIDR, subnets, VPN client address pool |
| `01_acm.tf` | Generate self-signed certificates using `tls` provider, import into ACM |
| `02_client_vpn.tf` | VPN endpoint, subnet associations, routes, authorization rules, CloudWatch logs |

---

## 3. Deployment Steps

### Step 1: Deploy AWS Load Balancer Controller (if not installed)

```bash
# Attach required LBC permissions to EKS node IAM Role (one-time)
aws iam create-policy \
  --policy-name AWSLoadBalancerControllerIAMPolicy \
  --policy-document file://iam-policy.json

helm repo add eks https://aws.github.io/eks-charts
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=eks-kexue \
  --set serviceAccount.create=true
```

### Step 2: Create Internal NLB (K8s resources)

```bash
kubectl --context=eks-kexue apply -f ./10_internal_ingress.yaml
```

```bash
# Wait for NLB creation to complete; get the internal DNS name (format: *.elb.us-east-1.amazonaws.com)
kubectl --context=eks-kexue get svc payment-internal-lb -n payment
# NAME                   TYPE           CLUSTER-IP   EXTERNAL-IP                        PORT(S)
# payment-internal-lb    LoadBalancer   ...          internal-*.elb.us-east-1.amazonaws.com   80:...
```

### Step 3: Create Client VPN (Terraform)

```bash
cd terraform/05_client_vpn
terraform init
terraform plan
terraform apply
```

```bash
# Get VPN endpoint DNS (written into the client configuration file)
terraform output vpn_endpoint_dns
```

### Step 4: Issue client certificates for users

```bash
# Export CA private key from tfstate (sensitive output)
terraform output -raw ca_private_key_pem > ca.key
terraform output -raw ca_cert_pem > ca.crt

# Issue a certificate for a new user (alice as example)
openssl genrsa -out alice.key 2048
openssl req -new -key alice.key -out alice.csr \
  -subj "/CN=alice/O=wdxxl"
openssl x509 -req -in alice.csr \
  -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out alice.crt -days 365

# Clean up CA private key (should not be kept locally long-term)
rm ca.key ca.csr
```

### Step 5: Distribute client configuration file (.ovpn)

```bash
# Download .ovpn configuration file from AWS Console
# Client VPN Endpoints → select endpoint → Download client configuration

# Embed client certificate into .ovpn file
cat >> client-config.ovpn <<EOF
<cert>
$(cat alice.crt)
</cert>
<key>
$(cat alice.key)
</key>
EOF
```

### Step 6: User connects to VPN and accesses internal services

```bash
# User imports .ovpn file using AWS VPN Client or OpenVPN and connects
# After connection, gets assigned a 172.16.x.x address

# Verify: access payment service via Internal NLB DNS
curl http://internal-<hash>.elb.us-east-1.amazonaws.com
# Expected: Hello, World!

# Verify: payment service is not accessible from public internet
curl http://internal-<hash>.elb.us-east-1.amazonaws.com  # from outside VPN → timeout
```

---

## 4. Production Upgrade Path: Auth0 SAML Authentication

The current Demo uses certificate authentication (one certificate per user; high operational overhead).
For production, it is recommended to switch to **Auth0 SAML**, unified with the existing OIDC system:

```
User → VPN connection → triggers SAML authentication → redirects to Auth0 login page
    → Auth0 verifies user identity → returns SAML assertion → VPN endpoint authorizes connection
```

**Benefits:**
- Unified user identity (same Auth0 account used for both kubectl OIDC and VPN)
- When an employee leaves, disabling their Auth0 account immediately revokes both kubectl and VPN access
- No need to manage certificate issuance, rotation, or revocation

**Terraform changes (`02_client_vpn.tf`):**

```hcl
# Replace the authentication_options block
authentication_options {
  type              = "federated-authentication"
  saml_provider_arn = aws_iam_saml_provider.auth0.arn
}

# Add SAML application configuration in terraform/02_auth0 (Auth0 side)
```

---

## 5. Security Boundary Summary

| Layer | Control Mechanism | Effect |
|---|---|---|
| Network layer | Internal NLB (scheme=internal) | Service has no public IP; unreachable from the internet |
| Access layer | AWS Client VPN (certificate/SAML authentication) | Only users with valid certificates or Auth0 accounts can connect |
| Transport layer | VPN TLS encryption | Traffic from corporate network to VPC is fully encrypted |
| K8s layer | NetworkPolicy ipBlock | Restricts pod access to traffic from private subnets only |
| Audit layer | CloudWatch VPN connection logs | Records each VPN connection's user, time, and IP |
