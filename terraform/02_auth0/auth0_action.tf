# https://registry.terraform.io/providers/auth0/auth0/latest/docs/resources/action
# EKS OIDC Provider groups claim must be set to "groups" (not namespaced)
# Auth0 Actions silently drop non-namespaced custom claims UNLESS the claim
# name appears in the OIDC standard list. Workaround: add to both idToken and
# accessToken, and also try the bare "groups" key — some Auth0 tenants allow it.
resource "auth0_action" "inject_groups" {
  name    = "inject-groups-from-app-metadata"
  runtime = "node22"
  deploy  = true

  code = <<-EOT
    exports.onExecutePostLogin = async (event, api) => {
      const groups = event.user.app_metadata?.groups || [];
      api.idToken.setCustomClaim('https://kexue.com/groups', groups);
    };
  EOT

  supported_triggers {
    id      = "post-login"
    version = "v3"
  }
}

# https://registry.terraform.io/providers/auth0/auth0/latest/docs/resources/trigger_actions
resource "auth0_trigger_actions" "login_flow" {
  trigger = "post-login"

  actions {
    id           = auth0_action.inject_groups.id
    display_name = auth0_action.inject_groups.name
  }
}
