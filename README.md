# Multi-Tenant Kubernetes Cluster on EKS

Design and implement a multi-tenant Kubernetes cluster supporting multiple independent development teams to deploy services securely in isolation within the same cluster.

---

## Requirements Coverage

| Requirement | Implementation | Files | Status |
|---|---|---|---|
| Namespace as tenancy unit | `developer` / `payment` two independent Namespaces | `demo-yaml/namespace.yaml` | ✅ |
| kubectl access limited to own Namespace | RBAC Role + RoleBinding bound to Auth0 user groups | `demo-yaml/rbac_*.yaml` | ✅ |
| OIDC authentication (AuthN) | Auth0 + kubelogin, `kubectl` triggers browser login | `terraform/02_auth0/` | ✅ |
| Access only own Namespace (AuthZ) | RoleBinding scoped to Namespace, no ClusterRole access | `demo-yaml/rbac_*.yaml` | ✅ |
| Cannot manage cluster-scoped resources | Role has no ClusterRole permissions (verified Forbidden) | `demo-yaml/README.md` | ✅ |
| Cannot create DaemonSet | Role has only get/list for DaemonSet, no create | `demo-yaml/rbac_*.yaml` | ✅ |
| Cross-Namespace network isolation | NetworkPolicy default-deny + selective allow | `demo-yaml/04_network.yaml` `08_default_deny_network.yaml` | ✅ |
| Noisy Neighbor protection | ResourceQuota + LimitRange + NodeSelector + Taint | `demo-yaml/05_noisy.yaml` `06_resource_quota.yaml` | ✅ |
| Internal/VPN service access | Internal NLB + AWS Client VPN | `demo-yaml/10_internal_ingress.yaml` `terraform/05_client_vpn/` | ✅ |
| Monitoring / Alerting / SLO | Blackbox Probe + PrometheusRule (burn rate alerts) | `demo-yaml/09_monitoring.yaml` | ✅ |
| Terraform-managed infrastructure | VPC / Auth0 / EKS / Client VPN all managed as IaC | `terraform/` | ✅ |

---

## Architecture Overview

```
Corporate users (VPN internal access)
        │
        │ AWS Client VPN (TLS / Auth0 SAML)
        ▼
┌───────────────────────────────────────────────────────────────────┐
│  VPC  26.119.0.0/16  (us-east-1)                                  │
│                                                                   │
│  Public Subnet ── Internet Gateway ── NAT Gateway                 │
│                                                                   │
│  Private Subnet 1a / 1b  (EKS nodes run here)                     │
│  ┌────────────────────────────────────────────────────────────┐   │
│  │  EKS Cluster: eks-kexue (K8s 1.35)                        │   │
│  │                                                            │   │
│  │  AuthN: Auth0 OIDC → kubelogin → kubectl                  │   │
│  │  AuthZ: RBAC RoleBinding (per Namespace)                   │   │
│  │                                                            │   │
│  │  ┌──────────────────┐    ┌──────────────────┐             │   │
│  │  │ ns: developer    │    │ ns: payment       │             │   │
│  │  │ team: developer  │    │ team: payment     │             │   │
│  │  │                  │    │                   │             │   │
│  │  │ RBAC: read/write │    │ RBAC: read-only   │             │   │
│  │  │ ResourceQuota    │    │ ResourceQuota      │             │   │
│  │  │ NetworkPolicy    │    │ NetworkPolicy      │             │   │
│  │  │ (default-deny)   │    │ (default-deny      │             │   │
│  │  │                  │    │  + cross-ns        │             │   │
│  │  │ NodeSelector:    │    │    isolation)      │             │   │
│  │  │  team=developer  │    │                   │             │   │
│  │  │                  │    │ PDB: min 1 replica │             │   │
│  │  └──────────────────┘    └──────────────────┘             │   │
│  │                                                            │   │
│  │  ns: monitoring (kube-prometheus-stack)                    │   │
│  │  Blackbox Exporter → PrometheusRule → AlertManager         │   │
│  │                                                            │   │
│  └────────────────────────────────────────────────────────────┘   │
│                                                                   │
│  Internal NLB (scheme=internal) ← VPN users access internal svc   │
└───────────────────────────────────────────────────────────────────┘
        │
        │ Auth0 (OIDC Provider)
        │ • kubectl authentication
        │ • Production can extend to VPN SAML auth (unified identity)
        ▼
  dev-z5dr5yp1265y7tvn.us.auth0.com
```

---

## Repository Structure

```
01_multi-tenant/
├── terraform/
│   ├── 01_network/       # VPC, subnets, IGW, NAT, route tables
│   ├── 02_auth0/         # Auth0 Application, users, OIDC Action
│   ├── 03_eks/           # EKS IAM Identity Provider
│   ├── 04_eksctl/        # eksctl cluster.yaml (EKS cluster + NodeGroup)
│   └── 05_client_vpn/    # AWS Client VPN endpoint (internal VPN access)
│
└── demo-yaml/            # Kubernetes manifests (numbered by feature)
    ├── namespace.yaml           # 01. Namespace definitions
    ├── rbac_developer.yaml      # 02. developer team RBAC
    ├── rbac_payment.yaml        # 03. payment team RBAC
    ├── 01_test_secret.yaml      # Verify: Secret cross-Namespace isolation
    ├── 02_daemonset.yaml        # Verify: DaemonSet creation permission restriction
    ├── 03_dep_service.yaml      # Basic Deployment + Service
    ├── 04_network.yaml          # payment cross-Namespace network isolation
    ├── 05_noisy.yaml            # Noisy Neighbor: NodeSelector + Taint
    ├── 06_resource_quota.yaml   # ResourceQuota + LimitRange
    ├── 07_pdb.yaml              # PodDisruptionBudget
    ├── 08_default_deny_network.yaml  # Default-deny network policy base
    ├── 09_monitoring.yaml       # SLO monitoring + alert rules
    ├── 10_internal_ingress.yaml # Internal NLB (VPN access)
    ├── README.md                # Feature verification commands (with expected output)
    ├── README_01.md             # kubelogin configuration steps
    ├── README_02_observability.md  # SLO / alerting / Runbook
    └── README_03_vpn.md         # Internal VPN architecture and deployment steps
```

---

## Complete Deployment Steps

> **Prerequisites**
> - AWS CLI configured with `wdxxl-virgina` profile
> - Terraform >= 1.11.4, eksctl 0.226.0, kubectl, helm installed
> - S3 bucket `wdxxl-tf-virginia-infra` manually created (for storing tfstate)

```bash
aws --profile wdxxl-virgina s3api create-bucket \
  --bucket wdxxl-tf-virginia-infra --region us-east-1
```

---

### Step 1: Network Infrastructure

```bash
cd terraform/01_network
export AWS_PROFILE="wdxxl-virgina"
terraform init && terraform apply
```

Creates: VPC (`26.119.0.0/16`), public/private subnets (2 AZs each), IGW, NAT instance, route tables.

---

### Step 2: Auth0 OIDC Configuration

```bash
cd terraform/02_auth0
terraform init && terraform apply
```

Creates: Auth0 Application, test users (developer / payment), OIDC Action (injecting `groups` claim).

> See `../02_✅_auth0.md` and `../03_✅_kubelogin.md` for detailed configuration

---

### Step 3: Create EKS Cluster

```bash
# Verify identity
aws sts get-caller-identity --profile wdxxl-virgina

cd terraform/04_eksctl
eksctl --profile wdxxl-virgina create cluster -f ./cluster.yaml
```

Key cluster configuration:
- VPC CNI with NetworkPolicy enabled (`enableNetworkPolicy: true`)
- Auth0 as OIDC Identity Provider (`identityProviders` field)
- Managed NodeGroup, Spot instances (t3.medium / t3a.medium / t3.large)

```bash
# Configure kubeconfig
aws eks update-kubeconfig --name eks-kexue --region us-east-1 --profile wdxxl-virgina
kubectl config rename-context \
  arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue eks-kexue
```

---

### Step 4: Tenant Resources (Kubernetes Manifests)

> The following commands use the `eks-kexue` (cluster-admin) context.

```bash
cd demo-yaml

# 4-1. Namespace + RBAC + quotas (base isolation layer)
kubectl --context=eks-kexue apply -f ./namespace.yaml
kubectl --context=eks-kexue apply -f ./06_resource_quota.yaml
kubectl --context=eks-kexue apply -f ./rbac_developer.yaml
kubectl --context=eks-kexue apply -f ./rbac_payment.yaml

# 4-2. Application resources
kubectl --context=eks-kexue apply -f ./01_test_secret.yaml
kubectl --context=eks-kexue apply -f ./02_daemonset.yaml
kubectl --context=eks-kexue apply -f ./03_dep_service.yaml   # payment replicas=2
kubectl --context=eks-kexue apply -f ./07_pdb.yaml           # requires replicas >= 2

# 4-3. Network policies (order matters: default-deny first, then selective allow)
kubectl --context=eks-kexue apply -f ./08_default_deny_network.yaml
kubectl --context=eks-kexue apply -f ./04_network.yaml

# 4-4. Noisy Neighbor protection
kubectl --context=eks-kexue apply -f ./05_noisy.yaml
```

---

### Step 5: Kubelogin (Developer OIDC Login)

Configure developers to access the cluster via `kubectl` using Auth0 accounts:

```bash
# Configure OIDC credentials (see demo-yaml/README_01.md for details)
kubectl config set-credentials oidc \
  --exec-api-version=client.authentication.k8s.io/v1 \
  --exec-interactive-mode=IfAvailable \
  --exec-command=kubectl \
  --exec-arg=oidc-login \
  --exec-arg=get-token \
  --exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
  --exec-arg="--oidc-client-id=<CLIENT_ID>" \
  --exec-arg="--oidc-client-secret=<CLIENT_SECRET>" \
  --exec-arg="--oidc-extra-scope=email"

kubectl config set-context oidc \
  --cluster=arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue \
  --user=oidc
```

> ⚠️ Retrieve client-secret from AWS Secrets Manager; do not commit it to the repository.

**Verify RBAC isolation:**

```bash
# developer user can only access developer namespace
kubectl --context=oidc get secret -n developer     # ✅ Returns normally
kubectl --context=oidc get secret -n payment       # ✅ Forbidden

# developer user cannot create DaemonSet
kubectl --context=oidc apply -f ./02_daemonset.yaml  # ✅ Forbidden

# developer user cannot access cluster-scoped resources
kubectl --context=oidc get clusterrole              # ✅ Forbidden
```

---

### Step 6: Observability

```bash
# Install kube-prometheus-stack
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace

# Deploy SLO monitoring rules
kubectl --context=eks-kexue apply -f ./09_monitoring.yaml
```

**SLO Definitions:**

| Tenant | SLI | SLO | Error Budget (30 days) |
|---|---|---|---|
| payment | HTTP success rate | 99.9% | 43 minutes |
| payment | p99 latency | < 200ms | — |
| developer | HTTP success rate | 99.0% | 7.2 hours |

**Alert Summary:**

| Alert | Trigger Condition | Severity | Route |
|---|---|---|---|
| `PaymentSLOFastBurn` | 1h error rate > 2% | critical | PagerDuty |
| `PaymentSLOSlowBurn` | 6h error rate > 0.5% | warning | Slack |
| `PaymentHighLatency` | latency > 200ms | warning | Slack |
| `PaymentDeploymentDown` | available replicas = 0 | critical | PagerDuty |
| `NamespaceQuotaNearLimit` | quota usage > 90% | warning | Slack |
| `KubernetesAuthFailureSpike` | APIServer 401/s > 1 | warning | Slack |

> Full Runbook at `demo-yaml/README_02_observability.md`

---

### Step 7: Internal / VPN Access

```bash
# K8s side: create Internal NLB (private IP only, no public routing)
kubectl --context=eks-kexue apply -f ./10_internal_ingress.yaml

# Verify NLB type (EXTERNAL-IP should be internal-*.elb.amazonaws.com)
kubectl --context=eks-kexue get svc payment-internal-lb -n payment

# Infrastructure side: create Client VPN endpoint
cd ../terraform/05_client_vpn
terraform init && terraform apply
```

```bash
# Issue client certificates for users
terraform output -raw ca_private_key_pem > ca.key
terraform output -raw ca_cert_pem       > ca.crt

openssl genrsa -out alice.key 2048
openssl req -new -key alice.key -out alice.csr -subj "/CN=alice/O=wdxxl"
openssl x509 -req -in alice.csr -CA ca.crt -CAkey ca.key \
  -CAcreateserial -out alice.crt -days 365
rm ca.key  # Delete CA private key immediately after use
```

**Verify (after connecting to VPN):**

```bash
# Access payment service via Internal NLB DNS (within VPN)
curl http://internal-<hash>.elb.us-east-1.amazonaws.com
# ✅ Hello, World!

# Same address from public internet → timeout (no public routing)
```

> Production upgrade path: change VPN authentication to Auth0 SAML, unified with kubectl OIDC identity.
> See `demo-yaml/README_03_vpn.md`

---

## Design Decision Notes

### Authentication and Authorization

**Why Auth0 instead of Okta?**
Auth0 has a free Developer plan with no business email required. Okta Free Trial requires a business email.
Both are equivalent in production; configuration is the same (both support OIDC + SAML).

**Why bind RBAC to user groups instead of emails?**
The final version of demo-yaml uses `kind: Group` + `groupsClaim` (injected by Auth0 Action).
Individual email bindings do not scale; team membership changes require modifying K8s resources.
With user groups: only adjust the user's group in Auth0; K8s RBAC requires no changes.

### Network Isolation

**Why default-deny rather than just configuring isolation for payment?**
Configuring NetworkPolicy only for specific namespaces creates asymmetric protection.
Default-deny is the foundational "zero trust" network posture: all traffic is denied by default, only explicitly declared traffic is allowed.
This ensures new services cannot accidentally become reachable due to forgotten NetworkPolicy configuration.

**Why use ipBlock for the Internal NLB NetworkPolicy?**
Traffic from NLB to pods has source IPs from VPC subnet node IPs (`26.119.128.0/20`),
which are outside the K8s pod network — `namespaceSelector` / `podSelector` cannot match them; `ipBlock` must be used.

### Noisy Neighbor

**Why three layers of protection are necessary:**
- **ResourceQuota**: limits total resource ceiling per Namespace, preventing one team from exhausting cluster resources
- **LimitRange**: enforces resource declarations on every Pod, eliminating BestEffort QoS Pods
- **NodeSelector + Taint**: physical node isolation, payment team's high-priority workloads do not share nodes with developer

### SLO and Alerting

**Why burn rate instead of simple threshold alerts?**
Simple thresholds (e.g., "trigger if error rate > 0.1%") generate excessive noise during brief spikes.
Burn rate describes "the rate at which the error budget is being consumed at the current rate," which is more operationally meaningful:
- Fast burn (1h window): requires immediate response
- Slow burn (6h window): requires investigation but not urgent
The two-tier combination reduces false positives while not missing slow degradations.

### VPN Access

**Why Client VPN instead of Site-to-Site VPN?**
Site-to-Site VPN connects two fixed networks (corporate IDC ↔ VPC), suited for fixed office networks.
Client VPN is a "user-to-cloud" model, supporting remote work scenarios, better suited to modern SaaS company workflows.
The two are not mutually exclusive; large enterprises typically use both.

---

## Security Notes

> ⚠️ **Known issue**: Early commits in this repository contain plaintext Auth0 client secrets and test account passwords (see `demo-yaml/README_01.md`). Affected credentials should be rotated immediately; sensitive information going forward should be stored in AWS Secrets Manager.

**Credential Management Standards (should be followed):**
- OIDC client-secret → AWS Secrets Manager, injected via External Secrets Operator
- CA private key (Client VPN) → delete immediately after issuance; must not appear in git history or tfstate plaintext
- Break-glass kubeconfig → AWS Secrets Manager, used only when Auth0 is unavailable
- Terraform tfstate → stored in S3 (already configured), recommend enabling S3 encryption and versioning

**Break-glass procedure:**
When Auth0 / OIDC fails, all developer kubectl access is interrupted. Emergency procedure:

```bash
# Retrieve break-glass kubeconfig from Secrets Manager
aws secretsmanager get-secret-value \
  --secret-id eks/break-glass-kubeconfig \
  --query SecretString --output text > /tmp/bk.kubeconfig

kubectl --kubeconfig=/tmp/bk.kubeconfig get nodes
```
