## OIDC first
### 1. okta
* https://developer.okta.com/blog/2021/10/08/secure-access-to-aws-eks
* https://help.okta.com/en-us/content/topics/apps/apps_app_integration_wizard_oidc.htm
* 👀 - https://developer.okta.com/blog/2021/11/08/k8s-api-server-oidc
  * https://www.okta.com/free-trial/ need business email ❌
  * okta - oauth - dev-z5dr5yp1265y7tvn
* https://registry.terraform.io/providers/okta/okta/latest/docs/resources/auth_server
* 👀 https://auth0.com/blog/terraform-eks-java-microservices/

### 2. github 👀
* https://www.youtube.com/watch?v=HvVPNZuEGyw
* https://dev.to/aws-builders/securely-access-amazon-eks-with-github-actions-and-openid-connect-2im2
* https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws
```bash
1. Register Github as OIDC Identity Provider
  * URL: token.actions.githubsercontent.com
  * Thumbprints - 
  * ARN: Copy
2. Create IAM Role With Trust Policy
  * IAM Role - Web Identity
3. Attach Least_Priviledge Permissions
```

## Tenant
* https://docs.aws.amazon.com/eks/latest/best-practices/tenant-isolation.html


## 
* https://github.com/eksctl-io/eksctl/blob/main/examples/27-oidc-provider.yaml

## Others
* [How do I troubleshoot an OIDC provider and IRSA in Amazon EKS?](https://www.youtube.com/watch?v=4NnJf9SUf0Y)
* EKS Amazon VPC-CNI AddOns - https://dhruv-mavani.medium.com/network-policies-implementation-with-vpc-cni-on-eks-e910a7d0cc44