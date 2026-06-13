## 1. Auth0 - https://manage.auth0.com/
* Applications -> Create Application named wdxxl_eks
* Settings ->
    * Domain - dev-z5dr5yp1265y7tvn.us.auth0.com
    * Client ID - HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE
    * Client Secret - D7PTUAiO5bqU90c1ZrTo99twCMu_u3iggZDGNpoPzOFDGvRDbR4cfGfbBwF-fsS6
    * Allowed Callback URLs - http://localhost:8000
    * Allowed Web Origins - http://localhost:8000
    * Application Type - Regular Web Application

## 2. IAM - Identity Providers
* Create Identity Providers
  * Provider Type: OpenID Connect
  * Provider URL: https://dev-z5dr5yp1265y7tvn.us.auth0.com/
  * Audience: HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE

## 3. EKS - Access - OIDC Provider
* Add Provider
    * oauth
    * https://dev-z5dr5yp1265y7tvn.us.auth0.com/
    * HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE
    * Username claim - email
    * Groups claim - **https://kexue.com/groups**
    * ⚠️ Auth0 silently drops non-namespaced custom claims. Must use namespaced URL form.
    *    Auth0 Action injects: `api.idToken.setCustomClaim('https://kexue.com/groups', groups)`
* Takes about 10 minutes to become Active.

## OAuth Web UI
* User Management -> User
    * developer@kexue.com / qwer1234!@#$
    * Go to Details and manually Verify - the test email domain is non-standard, which causes developer@kexue.com to be unverified

## 4. cli Login test?
check 02_auth0.md

## Links
* https://community.auth0.com/t/kubernetes-api-with-oidc-in-auth0/68670
* https://auth0.com/blog/terraform-eks-java-microservices/
* https://developer.hashicorp.com/vault/tutorials/auth-methods/oidc-auth
