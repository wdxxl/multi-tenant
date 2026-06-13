## Steps
```bash
eksctl version
# 0.226.0
```

1. Verify identity is correct before proceeding
```bash
aws sts get-caller-identity --profile wdxxl-virgina
```

Refer to logs/01_create.logs for output, cluster
```bash
eksctl --profile wdxxl-virgina create cluster -f ./cluster.yaml
```

Add NodeGroup later
```bash
eksctl create nodegroup -f ./cluster.yaml --profile wdxxl-virgina
```

Delete a specific NodeGroup later
```bash
eksctl delete nodegroup --only-missing -f ./cluster.yaml --profile wdxxl-virgina
eksctl delete nodegroup --only-missing -f ./cluster.yaml --profile wdxxl-virgina --approve
```

!! CAUTION!! Tear down EKS cluster
```bash
eksctl --profile wdxxl-virgina delete cluster -f ./cluster.yaml
```

## Operations
### 3. update-kubeconfig
3.1 Test EKS config setup
```bash
aws eks update-kubeconfig --name eks-kexue --region us-east-1 --profile wdxxl-virgina
```

```bash
kubectl config view
kubectl config rename-context arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue eks-kexue
kubectl config use-context eks-kexue
kubectl config get-contexts
```

### 4. Issue01 Why nodes do not exist
```bash
kubectl --context=eks-kexue get nodes
# Tips of nat -  source_dest_check      = false # Must be disabled for NAT instance, otherwise AWS drops forwarded packets
```

## OIDC
* https://docs.aws.amazon.com/eks/latest/userguide/enable-iam-roles-for-service-accounts.html
```bash
cluster_name=eks-kexue
oidc_id=$(aws --profile wdxxl-virgina eks describe-cluster --name $cluster_name --query "cluster.identity.oidc.issuer" --output text | cut -d '/' -f 5)
echo $oidc_id
```
Output: B319756AA15E17B81EAD2E9CB1BB2622

```bash
aws --profile wdxxl-virgina iam list-open-id-connect-providers
```

* 1. EKS built-in OIDC (for IRSA) - already auto-associated
```bash
eksctl --profile wdxxl-virgina utils associate-iam-oidc-provider --cluster eks-kexue 
# 2026-06-01 20:46:40 [ℹ]  IAM Open ID Connect provider is already associated with cluster "eks-kexue" in "us-east-1"
```

* 2. Auth0 OIDC Identity Provider (for kubectl oidc-login)
  * Configuration written into cluster.yaml `identityProviders` field
  * Auto-associated on cluster creation; for an existing cluster use the following command to associate separately:
```bash
eksctl --profile wdxxl-virgina associate-identity-provider -f ./cluster.yaml
```
  * Verify it is active:
```bash
aws --profile wdxxl-virgina eks list-identity-provider-configs --cluster-name eks-kexue
```
  * ⚠️ groups_claim = https://kexue.com/groups (namespaced claim injected by Auth0 Action, not plain "groups")
