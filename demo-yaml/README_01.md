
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

Never -> IfAvailable
```bash
kubectl oidc-login clean && 

kubectl config set-credentials oidc \
  --exec-api-version=client.authentication.k8s.io/v1 \
  --exec-interactive-mode=IfAvailable \
  --exec-command=kubectl \
  --exec-arg=oidc-login \
  --exec-arg=get-token \
  --exec-arg="--oidc-issuer-url=https://dev-z5dr5yp1265y7tvn.us.auth0.com/" \
  --exec-arg="--oidc-client-id=HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE" \
  --exec-arg="--oidc-client-secret=D7PTUAiO5bqU90c1ZrTo99twCMu_u3iggZDGNpoPzOFDGvRDbR4cfGfbBwF-fsS6" \
  --exec-arg="--oidc-extra-scope=email"
```

```bash
kubectl config set-context oidc \
 --cluster=arn:aws:eks:us-east-1:022569171223:cluster/eks-kexue \
 --user=oidc
```
