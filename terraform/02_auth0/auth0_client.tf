# https://registry.terraform.io/providers/auth0/auth0/latest/docs/resources/client
# terraform import auth0_client.my_client "HAkGJAYFeP1pUzxE5l1Whc2ZSAxLOCTE"
resource "auth0_client" "my_client" {
  name                = "wdxxl_eks"               # manually when create
  app_type            = "regular_web"             # manually when create
  callbacks           = ["http://localhost:8000"] # manually
  allowed_logout_urls = ["http://localhost:8000"] # manually

  allowed_clients                      = []
  allowed_origins                      = []
  async_approval_notification_channels = []
  client_metadata                      = {}
  client_aliases                       = []
  cross_origin_auth                    = false
  is_token_endpoint_ip_header_trusted  = false


  custom_login_page_on        = true
  is_first_party              = true
  oidc_conformant             = true
  require_proof_of_possession = false
  sso                         = true

  grant_types = [
    "authorization_code",
    "implicit",
    "refresh_token",
    "client_credentials",
  ]

  jwt_configuration {
    lifetime_in_seconds = 36000
    secret_encoded      = false
    alg                 = "RS256"
  }

  native_social_login {
    apple {
      enabled = false
    }
    facebook {
      enabled = false
    }
    google {
      enabled = false
    }
  }

  refresh_token {
    expiration_type              = "non-expiring"
    idle_token_lifetime          = 2592000
    infinite_idle_token_lifetime = true
    infinite_token_lifetime      = true
    leeway                       = 0
    rotation_type                = "non-rotating"
    token_lifetime               = 31557600
  }
}

