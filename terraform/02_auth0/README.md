# How to set up Terraform integration
## terraform import
### 01. oauth2: "access_denied" -  You need to create a \"client-grant\" associated to this API."
* auth0 Applications - Applications -> wdxxl_eks
* API Access -> Client Access
* 4/252 permissions granted - read:client_grants / create:client_grants / delete:client_grants / update:client_grants

### 02. 403 Forbidden: Insufficient scope, expected any of: read:clients,read:client_keys,read:client_credentials,read:client_summary
* 252/252 permissions granted


```bash
kubectl oidc-login clean
```

* https://community.auth0.com/t/how-do-i-get-user-metadata-in-the-login/71465
* https://auth0.com/docs/get-started/apis/scopes/sample-use-cases-scopes-and-claims#add-custom-claims-to-a-token

```bash
kubectl oidc-login clean
kubectl oidc-login get-token \
  --oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/ \
  --oidc-client-id=HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE \
  --oidc-client-secret=D7PTUAiO5bqU90c1ZrTo99twCMu_u3iggZDGNpoPzOFDGvRDbR4cfGfbBwF-fsS6 \
  --oidc-extra-scope="openid profile email" 2>/dev/null | python3 -c "
import sys, json, base64
t = json.load(sys.stdin)['status']['token']
payload = t.split('.')[1]
padding = 4 - len(payload) % 4
if padding != 4:
    payload += '=' * padding
print(json.dumps(json.loads(base64.urlsafe_b64decode(payload)), indent=2))
"
```

```bash
{
  "https://kexue.com/groups": [
    "developer-team",
    "app-metadata"
  ],
  "nickname": "developer",
  "name": "developer@kexue.com",
  "picture": "https://s.gravatar.com/avatar/a7520cdede340697b1b91e10121ca239?s=480&r=pg&d=https%3A%2F%2Fcdn.auth0.com%2Favatars%2Fde.png",
  "updated_at": "2026-06-05T14:47:26.100Z",
  "email": "developer@kexue.com",
  "email_verified": true,
  "iss": "https://dev-z5dr5yp1265y7tvn.us.auth0.com/",
  "aud": "HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE",
  "sub": "auth0|6a1d88e253eaaa994e2287ba",
  "iat": 1780717079,
  "exp": 1780753079,
  "sid": "ZtdmIFKcClVvcFzxsWMGAo8HyFD2YPDp",
  "nonce": "7f7pRya58HZBr-IxvpjxxvKxAsBiZOcYzVTBs-jQ8KY"
}
```


### 
```bash
kubectl config set-credentials oidc-developer2 \
--exec-api-version=client.authentication.k8s.io/v1 \
--exec-interactive-mode=IfAvailable \
--exec-command=kubectl \
--exec-arg=oidc-login \
--exec-arg=get-token \
--exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
--exec-arg="--oidc-client-id=HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE" \
--exec-arg="--oidc-client-secret=D7PTUAiO5bqU90c1ZrTo99twCMu_u3iggZDGNpoPzOFDGvRDbR4cfGfbBwF-fsS6" \
--exec-arg="--oidc-extra-scope=email"

kubectl config set-context oidc-developer2 \
--cluster=arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue \
--user=oidc-developer2
```