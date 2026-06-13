## Links
* https://github.com/int128/kubelogin

## 01. Prepare
```bash
brew install kubelogin

kubectl krew install oidc-login
# kubectl krew upgrade
``` 

```bash
kubectl oidc-login clean
# Deleted the token cache from /Users/wangkexue/.kube/cache/oidc-login
# Deleted the token cache from the keyring
```

```bash
kubectl oidc-login clean
```

## 02. ✅ Success case
### Step 01 - 
```bash
kubectl oidc-login setup --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/ --oidc-client-id=HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE --oidc-client-secret=kIJYa04NKs97PY1YSj5sVyF_GYZRMtUFhLcPj_Hm0FkTzI37ARsGhFrgDGjOT_YV --oidc-extra-scope=email
```

Never -> IfAvailable
```bash
kubectl config set-credentials oidc \
  --exec-api-version=client.authentication.k8s.io/v1 \
  --exec-interactive-mode=IfAvailable \
  --exec-command=kubectl \
  --exec-arg=oidc-login \
  --exec-arg=get-token \
  --exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
  --exec-arg="--oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j" \
  --exec-arg="--oidc-client-secret=kIJYa04NKs97PY1YSj5sVyF_GYZRMtUFhLcPj_Hm0FkTzI37ARsGhFrgDGjOT_YV" \
  --exec-arg="--oidc-extra-scope=email"
```

```bash
kubectl config set-context oidc \
 --cluster=arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue \
 --user=oidc
```

```bash
kubectl config get-contexts          
CURRENT   NAME        CLUSTER                                                AUTHINFO                                               NAMESPACE
*         eks-kexue   arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue   arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue   
          oidc        arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue   oidc   
```


## ✅ Resolved - groups claim root cause analysis
**Root cause**: Auth0 silently drops non-namespaced custom claims (such as `groups`); the URL-format namespace must be used.

**Fix**: Auth0 Action changed to `api.idToken.setCustomClaim('https://kexue.com/groups', groups)`

**EKS OIDC Provider configuration must be updated accordingly**: Groups claim → `https://kexue.com/groups`

Verification command (token now contains `https://kexue.com/groups`):
```bash
kubectl oidc-login clean
kubectl oidc-login get-token \
  --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/ \
  --oidc-client-id=HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE \
  --oidc-client-secret=D7PTUAiO5bqU90c1ZrTo99twCMu_u3iggZDGNpoPzOFDGvRDbR4cfGfbBwF-fsS6 \
  --oidc-extra-scope="email" 2>/dev/null | python3 -c "
import sys, json, base64
t = json.load(sys.stdin)['status']['token']
payload = t.split('.')[1]
padding = 4 - len(payload) % 4
if padding != 4:
    payload += '=' * padding
print(json.dumps(json.loads(base64.urlsafe_b64decode(payload)), indent=2))
"
```

Expected result (groups correctly injected):
```json
{
  "https://kexue.com/groups": ["developer-team", "app-metadata"],
  "email": "developer@kexue.com",
  ...
}
```

```bash
% kubectl --context=oidc get nodes
kubectl --context=oidc get nodes
Error from server (Forbidden): nodes is forbidden: User "developer@kexue.com" cannot list resource "nodes" in API group "" at the cluster scope
```

please ignore the following stuff
---

# Common Error Fixes - Skip following
## Common Error 01 - Note: the trailing slash in issuer-URL is required, otherwise it will error
```bash
kubectl oidc-login setup --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com --oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j
# Authentication in progress...
# error: setup: authentication error: oidc error: oidc discovery error: oidc: issuer URL provided to client ("https://dev-z5dr5yp1265y7tvn.us.auth0.com") did not match the issuer URL returned by provider ("https://dev-z5dr5yp1265y7tvn.us.auth0.com/")
```
* developer@kexue.com / qwer1234!@#$

## Common Error 02 - 
```bash
% kubectl oidc-login setup --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/ --oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j
# Authentication in progress...
# error: setup: authentication error: authcode-browser error: authentication error: authorization code flow error: oauth2 error: 
# could not exchange the code and token: oauth2: "access_denied" "Unauthorized"
```

## Common Error 03 -
```bash
Authentication in progress...
error: setup: authentication error: authcode-browser error: authentication error: authorization code flow error: oauth2 error: 
authorization error: authorization error from server: access_denied User did not authorize the request
```

## This satisfies the requirement ✅
```bash
kubectl oidc-login setup --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/ --oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j --oidc-client-secret=kIJYa04NKs97PY1YSj5sVyF_GYZRMtUFhLcPj_Hm0FkTzI37ARsGhFrgDGjOT_YV --oidc-extra-scope=email
```

```bash
Authentication in progress...
## Authenticated with the OpenID Connect Provider

You got the token with the following claims:

```
{
"iss": "https://dev-z5dr5yp1265y7tvn.us.auth0.com/",
"aud": "31UFWASNVgr1b6nbTjC1SZuMk384F42j",
"sub": "auth0|6a1d88e253eaaa994e2287ba",
"iat": 1780323775,
"exp": 1780359775,
"sid": "hilnfRmduj5kJ_3SpIcoUyqZOCJs4Cb5",
"nonce": "bz-fGk-Jz7rcCG8wQLAbzEf7Zv1-5fJ04pHpxP9B62M"
}
```

## Set up the kubeconfig

You can run the following command to set up the kubeconfig:
```
kubectl config set-credentials oidc \
--exec-api-version=client.authentication.k8s.io/v1 \
--exec-interactive-mode=Never \
--exec-command=kubectl \
--exec-arg=oidc-login \
--exec-arg=get-token \
--exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
--exec-arg="--oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j" \
--exec-arg="--oidc-client-secret=kIJYa04NKs97PY1YSj5sVyF_GYZRMtUFhLcPj_Hm0FkTzI37ARsGhFrgDGjOT_YV"
```
```

## Set up the kubeconfig

You can run the following command to set up the kubeconfig:

User "oidc" set.
```bash
kubectl config set-credentials oidc \
  --exec-api-version=client.authentication.k8s.io/v1 \
  --exec-interactive-mode=IfAvailable \
  --exec-command=kubectl \
  --exec-arg=oidc-login \
  --exec-arg=get-token \
  --exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
  --exec-arg="--oidc-client-id=31UFWASNVgr1b6nbTjC1SZuMk384F42j" \
  --exec-arg="--oidc-client-secret=kIJYa04NKs97PY1YSj5sVyF_GYZRMtUFhLcPj_Hm0FkTzI37ARsGhFrgDGjOT_YV"
```

```bash
kubectl --context=oidc get nodes

kubectl config delete-context arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue 
kubectl config delete-context oidc
kubectl config get-contexts

  
kubectl config set-context oidc \
--cluster=arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue \
  --user=oidc

% kubectl --context=oidc get nodes
Please enter Username: developer@kexue.com
Please enter Password: error: You must be logged in to the server (Unauthorized)
```

