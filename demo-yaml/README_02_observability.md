# Observability and Operational Design

This document supplements the SRE observability layer design based on the multi-tenant case (developer + payment namespace),
covering four areas: SLO definitions, monitoring and alerting, failure scenario handling, and error budget strategy.

---

## File Structure

| File                             | Content                                              |
|----------------------------------|------------------------------------------------------|
| `06_resource_quota.yaml`         | ResourceQuota + LimitRange, prevents resource contention |
| `07_pdb.yaml`                    | PodDisruptionBudget, ensures availability during rolling upgrades/node maintenance |
| `08_default_deny_network.yaml`   | Default-deny network policy (defense-in-depth foundation) |
| `09_monitoring.yaml`             | Blackbox Probe + PrometheusRule (SLO alert rules)    |

---

## 1. SLO Definitions

SLO (Service Level Objective) is the core SRE tool for quantifying "how stable a service should be"
and driving change decisions through error budgets.

| Tenant    | SLI Metric          | SLO Target | Error Budget (30 days) | Priority      |
|-----------|---------------------|------------|------------------------|---------------|
| payment   | HTTP success rate (2xx) | 99.9%  | 43 minutes             | Core business |
| payment   | p99 response latency | < 200ms   | —                      | Core business |
| developer | HTTP success rate (2xx) | 99.0%  | 7.2 hours              | Dev environment |

**Design rationale:**
- payment maps to the core payment path; SLO is benchmarked against production core services
- developer is a dev/test environment; higher interruption tolerance is acceptable
- Differentiated SLOs between the two reflect business priority and determine alert routing strategy

---

## 2. Monitoring Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  monitoring namespace (kube-prometheus-stack)               │
│                                                             │
│  Blackbox Exporter ──HTTP probe──► payment svc :5000       │
│                    ──HTTP probe──► developer svc :5000      │
│                                                             │
│  Prometheus ◄── kube-state-metrics (pod/deployment metrics) │
│             ◄── kubelet (container CPU/memory metrics)      │
│             ◄── Blackbox probe results                      │
│                                                             │
│  PrometheusRule → AlertManager → PagerDuty / Slack         │
└─────────────────────────────────────────────────────────────┘
```

### Installing the monitoring stack

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  --set prometheus-node-exporter.enabled=true \
  --set prometheusOperator.enabled=true
```

```bash
kubectl --context=eks-kexue apply -f ./09_monitoring.yaml
```

### Verify probes are working

```bash
# View targets discovered by Prometheus
kubectl --context=eks-kexue port-forward svc/prometheus-kube-prometheus-prometheus \
  -n monitoring 9090:9090

# Open http://localhost:9090/targets in browser
# Should see two jobs: payment-http and developer-http

# Query current availability of payment
# Execute in Prometheus UI:
# probe_success{job="payment-http"}
```

---

## 3. Alert Rules and Routing

### Alert severity levels

| Alert Name                       | Trigger Condition          | Severity | Route                          |
|----------------------------------|----------------------------|----------|--------------------------------|
| `PaymentSLOFastBurn`             | 1h error rate > 2%         | critical | PagerDuty On-Call (immediate)  |
| `PaymentSLOSlowBurn`             | 6h error rate > 0.5%       | warning  | Slack #payment-oncall          |
| `PaymentHighLatency`             | p99 latency > 200ms        | warning  | Slack #payment-oncall          |
| `PaymentDeploymentDown`          | payment available replicas = 0 | critical | PagerDuty On-Call          |
| `DeveloperSLOBreach`             | 1h error rate > 5%         | warning  | Slack #dev-team                |
| `DeveloperDeploymentDown`        | developer available replicas = 0 | warning | Slack #dev-team          |
| `NamespaceQuotaNearLimit`        | quota usage > 90%          | warning  | Slack #platform-team           |
| `KubernetesAuthFailureSpike`     | APIServer 401/s > 1        | warning  | Slack #platform-team           |

### AlertManager routing configuration example (key fragment)

```yaml
# Configure in kube-prometheus-stack values.yaml
alertmanager:
  config:
    route:
      group_by: ['tenant', 'alertname']
      routes:
        - match:
            tenant: payment
            severity: critical
          receiver: pagerduty-payment
        - match:
            tenant: payment
            severity: warning
          receiver: slack-payment
        - match:
            tenant: developer
          receiver: slack-developer
    receivers:
      - name: pagerduty-payment
        pagerduty_configs:
          - service_key: <PAGERDUTY_SERVICE_KEY>
      - name: slack-payment
        slack_configs:
          - channel: '#payment-oncall'
            api_url: <SLACK_WEBHOOK_URL>
      - name: slack-developer
        slack_configs:
          - channel: '#dev-team'
            api_url: <SLACK_WEBHOOK_URL>
```

---

## 4. Failure Scenarios and Runbook

### Scenario 1: All Payment Pods Crash (`PaymentDeploymentDown` fires)

**Symptoms:**
- `PaymentDeploymentDown` critical alert fires, PagerDuty pages On-Call
- `probe_success{job="payment-http"}` = 0, HTTP probe fails
- Users report payment service unresponsive

**Investigation steps:**

```bash
# 1. Check pod status
kubectl --context=eks-kexue get pod -n payment -o wide

# 2. Check pod crash reason
kubectl --context=eks-kexue describe pod <pod-name> -n payment
kubectl --context=eks-kexue logs <pod-name> -n payment --previous

# 3. Check recent changes (was there a recent deployment?)
kubectl --context=eks-kexue rollout history deployment/my-payment-hello-world -n payment
```

**Resolution:**

```bash
# Rollback to the last stable version
kubectl --context=eks-kexue rollout undo deployment/my-payment-hello-world -n payment

# Confirm replicas recovered after rollback
kubectl --context=eks-kexue rollout status deployment/my-payment-hello-world -n payment
```

**Post-incident improvements:**
- Configure payment Deployment with `replicas: 2`, combined with `07_pdb.yaml`'s `minAvailable: 1`,
  to ensure service remains available when one replica crashes
- Check whether Liveness/Readiness Probe is configured to avoid unnecessary restarts due to probe timeouts

---

### Scenario 2: Noisy Neighbor — Developer Namespace Resource Exhaustion (`NamespaceQuotaNearLimit` fires)

**Symptoms:**
- `NamespaceQuotaNearLimit` alert fires; developer namespace CPU/Memory usage > 90%
- New Pods in developer fail to schedule: `Error: exceeded quota`

**Investigation steps:**

```bash
# Check current quota usage
kubectl --context=eks-kexue describe resourcequota developer-quota -n developer

# Find the Pod consuming the most resources
kubectl --context=eks-kexue top pod -n developer --sort-by=cpu

# Check for uncleaned test Deployments
kubectl --context=eks-kexue get deployment -n developer
```

**Resolution:**

```bash
# Clean up unnecessary test resources
kubectl --context=eks-kexue delete deployment <test-deployment> -n developer

# Or temporarily adjust quota (requires cluster-admin permission)
kubectl --context=eks-kexue edit resourcequota developer-quota -n developer
```

**Relationship with payment:**
The quotas for developer and payment in `06_resource_quota.yaml` are completely independent.
Developer exhausting its quota does not affect resource allocation in the payment namespace.
Payment nodes are physically isolated from developer via `nodeSelector` + taint (see `05_noisy.yaml`).

---

### Scenario 3: NetworkPolicy Misconfiguration Causes Service Unreachability

**Symptoms:**
- `probe_success{job="payment-http"}` drops from 1 to 0, but all pods are Running
- `PaymentSLOFastBurn` fires (HTTP probe failure = 100% error rate)

**Investigation steps:**

```bash
# 1. Confirm pods are responding (access from within payment namespace)
kubectl --context=eks-kexue exec -it curl-pod -n payment -- \
  curl --connect-timeout 3 my-payment-hello-world-service.payment:5000

# 2. Check active NetworkPolicies
kubectl --context=eks-kexue get networkpolicy -n payment
kubectl --context=eks-kexue describe networkpolicy payment-network-policy -n payment

# 3. Confirm monitoring namespace label is correct (determines whether Prometheus can access)
kubectl --context=eks-kexue get namespace monitoring --show-labels
```

**Resolution:**

```bash
# If monitoring namespace is missing the label
kubectl --context=eks-kexue label namespace monitoring \
  kubernetes.io/metadata.name=monitoring

# If NetworkPolicy is misconfigured, temporarily revert
kubectl --context=eks-kexue delete networkpolicy payment-network-policy -n payment
# Re-apply after investigation
kubectl --context=eks-kexue apply -f ./04_network.yaml
```

---

### Scenario 4: Auth0 OIDC Outage — Developers Cannot Log In to Cluster (`KubernetesAuthFailureSpike` fires)

**Symptoms:**
- `KubernetesAuthFailureSpike` alert fires; APIServer 401 error rate spikes
- All developers get `Unauthorized` when running `kubectl` commands
- payment service itself is normal (Blackbox probe still succeeds)

**Impact scope:**
- Affects all users authenticated via kubelogin + Auth0
- Does not affect existing connections and running Pods
- cluster-admin using break-glass kubeconfig is unaffected

**Resolution steps:**

```bash
# 1. Restore cluster access using break-glass kubeconfig
#    (break-glass kubeconfig should be stored in AWS Secrets Manager in advance)
aws secretsmanager get-secret-value \
  --secret-id eks/break-glass-kubeconfig \
  --query SecretString \
  --output text > /tmp/break-glass.kubeconfig

kubectl --kubeconfig=/tmp/break-glass.kubeconfig get nodes

# 2. Confirm Auth0 status (visit https://status.auth0.com/)

# 3. Verify OIDC configuration is correct
kubectl --kubeconfig=/tmp/break-glass.kubeconfig \
  get --raw /.well-known/openid-configuration

# 4. After Auth0 recovers, have developers re-fetch the token
kubectl oidc-login clean
```

**Prevention measures:**
- Rotate break-glass account kubeconfig every 90 days, stored in AWS Secrets Manager
- Configure SLA monitoring for Auth0 (Auth0 provides a status page)
- Inform developers of the break-glass procedure; document it in the internal wiki

---

## 5. Error Budget Strategy

Error Budget = (1 - SLO) × monthly total minutes

| Tenant    | SLO   | 30-day Error Budget | Trigger for current consumption |
|-----------|-------|---------------------|---------------------------------|
| payment   | 99.9% | 43 minutes          | Pause non-essential changes when > 50% consumed |
| developer | 99.0% | 7.2 hours           | Notify team when > 80% consumed |

**Policy rules:**

1. **Normal state (budget sufficient)**: allow normal release cadence; experimental changes permitted
2. **Budget > 50% consumed (payment)**: releases require additional review; high-risk changes deferred
3. **Budget exhausted (payment)**: freeze all developer namespace releases;
   focus resources on fixing payment stability issues
4. **After a major incident**: Post-Mortem must be completed and improvements implemented before resuming normal release cadence

---

## 6. Complete Apply Order

```bash
# Base resources (run as cluster-admin)
kubectl --context=eks-kexue apply -f ./namespace.yaml
kubectl --context=eks-kexue apply -f ./06_resource_quota.yaml  # quotas
kubectl --context=eks-kexue apply -f ./rbac_developer.yaml
kubectl --context=eks-kexue apply -f ./rbac_payment.yaml

# Applications
kubectl --context=eks-kexue apply -f ./01_test_secret.yaml
kubectl --context=eks-kexue apply -f ./02_daemonset.yaml
kubectl --context=eks-kexue apply -f ./03_dep_service.yaml    # Note: change payment replicas to 2
kubectl --context=eks-kexue apply -f ./07_pdb.yaml            # PDB (requires replicas >= 2)

# Network policies (order matters: default-deny first, then selective allow)
kubectl --context=eks-kexue apply -f ./08_default_deny_network.yaml
kubectl --context=eks-kexue apply -f ./04_network.yaml         # payment external isolation

# Noisy neighbor
kubectl --context=eks-kexue apply -f ./05_noisy.yaml

# Monitoring (requires kube-prometheus-stack to be installed)
kubectl --context=eks-kexue apply -f ./09_monitoring.yaml
```

> **Note**: The `replicas` of `my-payment-hello-world` in `03_dep_service.yaml` should be changed to `2`;
> otherwise `07_pdb.yaml`'s `minAvailable: 1` will block all node maintenance (drain will hang).
