# https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider
# IAM-level OIDC Provider — allows Auth0 users to access AWS resources via federated identity
# thumbprint: SHA-1 of root CA for dev-z5dr5yp1265y7tvn.us.auth0.com
#   How to obtain:
#   echo | openssl s_client -servername dev-z5dr5yp1265y7tvn.us.auth0.com \
#     -connect dev-z5dr5yp1265y7tvn.us.auth0.com:443 -showcerts 2>/dev/null \
#   | awk '/-----BEGIN CERTIFICATE-----/{c=""} {c=c"\n"$0} /-----END CERTIFICATE-----/{last=c} END{print last}' \
#   | openssl x509 -fingerprint -sha1 -noout
resource "aws_iam_openid_connect_provider" "auth0" {
  url = "https://dev-z5dr5yp1265y7tvn.us.auth0.com"

  client_id_list = [
    "HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE", # wdxxl_eks app client ID
  ]

  thumbprint_list = [
    "3b73c17e3df87cf3aa77f1389219eb5edd519e7f",
  ]

  tags = {
    Description = "Created by Terraform"
    Name        = "auth0-oidc-provider"
  }
}
#
## https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eks_identity_provider_config
## EKS-level OIDC configuration — controls username/groups mapping for kubectl oidc-login
## Can only be applied after the cluster exists; cluster is managed by 04_eksctl
#resource "aws_eks_identity_provider_config" "auth0" {
#  cluster_name = "eks-kexue"
#
#  oidc {
#    identity_provider_config_name = "auth0"
#    issuer_url                    = "https://dev-z5dr5yp1265y7tvn.us.auth0.com/"
#    client_id                     = "HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE"
#    username_claim                = "email"
#    groups_claim                  = "https://kexue.com/groups" # namespaced claim injected by Auth0 Action
#    username_prefix               = "-"                        # "-" means no prefix, preserving the original email
#  }
#
#  tags = {
#    Description = "Created by Terraform"
#    Name        = "auth0-eks-oidc"
#  }
#}
