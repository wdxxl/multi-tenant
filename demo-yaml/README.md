## let the cluster owner first setup some rbac first
```bash
aws eks update-kubeconfig --name eks-kexue --region us-east-1 --profile wdxxl-virgina
```

```bash
kubectl config view
kubectl config rename-context arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue eks-kexue
kubectl config use-context eks-kexue
kubectl config get-contexts
```

### 4. get nodes & rbac
```bash
kubectl --context=eks-kexue get nodes
```

```bash
kubectl --context=eks-kexue create -f  ./namespace.yaml
```

```bash
kubectl --context=eks-kexue apply -f  ./rbac_developer.yaml
kubectl --context=eks-kexue apply -f  ./rbac_payment.yaml
```

```bash
kubectl --context=eks-kexue delete -f  ./rbac_developer.yaml
kubectl --context=eks-kexue delete -f  ./rbac_payment.yaml
```

### 01. ✅ test secret
```bash
kubectl --context=eks-kexue apply -f  ./01_test_secret.yaml
```

```bash
kubectl --context=oidc get secret -n developer
kubectl --context=oidc get secret -n payment
```

* Expected
```
wangkexue@wangkexuedeMacBook-Air demo-yaml % kubectl --context=oidc get secret -n developer
NAME                TYPE     DATA   AGE
developer-secrets   Opaque   1      10m
wangkexue@wangkexuedeMacBook-Air demo-yaml % kubectl --context=oidc get secret -n payment
Error from server (Forbidden): secrets is forbidden: User "developer@kexue.com" cannot list resource "secrets" in API group "" in the namespace "payment"
```

### 02. ✅ test Daemonset 
```bash
kubectl --context=eks-kexue apply -f  ./02_daemonset.yaml
kubectl --context=eks-kexue get daemonset -A 
kubectl --context=eks-kexue get pod -A
kubectl --context=eks-kexue delete -f  ./02_daemonset.yaml
```

```bash
kubectl --context=oidc get daemonset -n developer
kubectl --context=oidc delete -f  ./02_daemonset.yaml
# Error from server (Forbidden): error when deleting "./02_daemonset.yaml": daemonsets.apps "my-daemonset" is forbidden: User "developer@kexue.com" cannot delete resource "daemonsets" in API group "apps" in the namespace "developer"

kubectl --context=oidc apply -f  ./02_daemonset.yaml
# Error from server (Forbidden): error when creating "./02_daemonset.yaml": daemonsets.apps is forbidden: User "developer@kexue.com" cannot create resource "daemonsets" in API group "apps" in the namespace "developer"
```

### 03. ✅ test Cluster Side Permission
```bash
kubectl --context=oidc get clusterRole 
# Error from server (Forbidden): clusterroles.rbac.authorization.k8s.io is forbidden: User "developer@kexue.com" cannot list resource "clusterroles" in API group "rbac.authorization.k8s.io" at the cluster scope
```

### 04. Test Deployment & Svc - not able to communicate each other
```bash
kubectl --context=oidc apply -f  ./03_dep_service.yaml
# as expected - User "developer@kexue.com" cannot get resource "deployments" in API group "apps" in the namespace "payment"
kubectl --context=eks-kexue apply -f  ./03_dep_service.yaml
# create both resource
kubectl --context=eks-kexue get pod -A
kubectl --context=oidc delete -f  ./03_dep_service.yaml
# ✅ as expected - User "developer@kexue.com" cannot delete resource "deployments" in API group "apps" in the namespace "payment"
kubectl --context=eks-kexue delete -f  ./03_dep_service.yaml

% kubectl --context=oidc exec -it curl-pod -n developer -- sh
# error: unable to upgrade connection: pods "curl-pod" is forbidden: User "developer@kexue.com" cannot create resource "pods/exec" in API group "" in the namespace "developer"
kubectl --context=eks-kexue exec -it curl-pod -n developer -- curl my-developer-hello-world-service:5000
# ✅ as expected - Hello, World!

# before apply networkPolicy
kubectl --context=eks-kexue exec -it curl-pod -n developer -- curl my-payment-hello-world-service.payment:5000
# ✅ as expected - Hello, World!

# apply apply networkPolicy try to make sure developer cannot access payment svc.
kubectl --context=oidc apply -f  ./04_network.yaml
# from server for: "./04_network.yaml": networkpolicies.networking.k8s.io "payment-network-policy" is forbidden: User "developer@kexue.com" cannot get resource "networkpolicies" in API group "networking.k8s.io" in the namespace "payment"
kubectl --context=eks-kexue apply -f  ./04_network.yaml
kubectl --context=eks-kexue exec -it curl-pod -n developer -- curl my-payment-hello-world-service.payment:5000
# ❌ - should NOT return Hello, World!

# EKS Amazon VPC-CNI AddOns - https://dhruv-mavani.medium.com/network-policies-implementation-with-vpc-cni-on-eks-e910a7d0cc44
# ✅ - Additional information - {"enableNetworkPolicy": "true"}
% kubectl --context=eks-kexue  get pod -n kube-system
NAME                              READY   STATUS    RESTARTS   AGE
aws-node-2c7s9                    2/2     Running   0          18h

# kubectl --context=eks-kexue set env daemonset aws-node -n kube-system ENABLE_NETWORK_POLICY=true 
# the line not work, need to update in vpc-cni addons
kubectl --context=oidc exec -it curl-pod -n developer -- curl --connect-timeout 3 my-payment-hello-world-service.payment:5000
# ✅ as expected - error: unable to upgrade connection: pods "curl-pod" is forbidden: User "developer@kexue.com" cannot create resource "pods/exec" in API group "" in the namespace "developer"
kubectl --context=eks-kexue exec -it curl-pod -n developer -- curl --connect-timeout 3 my-payment-hello-world-service.payment:5000
# ✅ as expected - curl: (28) Connection timed out after 3002 milliseconds
# command terminated with exit code 28
kubectl --context=eks-kexue exec -it curl-pod -n payment -- curl --connect-timeout 3 my-payment-hello-world-service.payment:5000
# ✅ as expected - Hello, World!
```

### 05. Noisy neighbor
```bash
wangkexue@wangkexuedeMacBook-Air eksctl % kubectl --context=eks-kexue get nodes
NAME                             STATUS   ROLES    AGE     VERSION
ip-26-119-133-89.ec2.internal    Ready    <none>   2m52s   v1.35.5-eks-3385e9b
ip-26-119-139-201.ec2.internal   Ready    <none>   20h     v1.35.5-eks-3385e9b

% kubectl --context=eks-kexue get nodes --show-labels

## 01. QoS & nodeSelector - app1-amd64-1a-spot-2 with label for nodeSelector Team
kubectl --context=oidc apply -f ./05_noisy.yaml
kubectl --context=oidc get pod -n developer -o wide
# ✅ as expected

## 02. taints - app1-amd64-1a-spot-3 with taints
# NoSchedule: only prevents new Pods from being scheduled; does not affect Pods already running on the node.
# NoExecute: both prevents new Pods from being scheduled AND evicts (deletes) Pods already running on the node (unless the Pod has a matching toleration).
kubectl --context=eks-kexue get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints
NAME                             TAINTS
ip-26-119-133-89.ec2.internal    <none>
ip-26-119-135-50.ec2.internal    [map[effect:NoSchedule key:tenant value:noisy]]
ip-26-119-139-201.ec2.internal   <none>

## taints & tolerations
kubectl --context=oidc apply -f ./05_noisy.yaml
kubectl --context=oidc get pod -n developer -o wide
NAME                                        READY   STATUS    RESTARTS        AGE    IP               NODE                             NOMINATED NODE   READINESS GATES
curl-pod                                    1/1     Running   5 (7m18s ago)   5h7m   26.119.140.133   ip-26-119-139-201.ec2.internal   <none>           <none>
my-developer-hello-world-cfffbd45b-627f8    1/1     Running   0               5h7m   26.119.139.245   ip-26-119-139-201.ec2.internal   <none>           <none>
my-developer-test-noisy-79555bcb78-57nz5    1/1     Running   0               18m    26.119.132.60    ip-26-119-133-89.ec2.internal    <none>           <none>
my-developer-test-noisy2-6976b549dc-8sxfw   1/1     Running   0               3s     26.119.132.52    ip-26-119-135-50.ec2.internal    <none>           <none>
# ✅ as expected
```
