# https://registry.terraform.io/providers/auth0/auth0/latest/docs/resources/user
# terraform import auth0_user.developer_kexue_com "auth0|6a1d88e253eaaa994e2287ba"
resource "auth0_user" "developer_kexue_com" {
  connection_name = "Username-Password-Authentication"
  name            = "developer@kexue.com"
  nickname        = "developer"
  email           = "developer@kexue.com"
  email_verified  = true
  password        = "qwer1234!@#$"
  app_metadata = jsonencode(
    {
      groups = [
        "developer-team",
        "app-metadata",
      ]
    }
  )
  user_metadata = jsonencode(
    {
      groups = [
        "developer-team",
        "user-metadata",
      ]
    }
  )
  lifecycle { ignore_changes = [password] }
}

resource "auth0_user" "developer2_kexue_com" {
  connection_name = "Username-Password-Authentication"
  name            = "developer2@kexue.com"
  nickname        = "developer2"
  email           = "developer2@kexue.com"
  email_verified  = true
  password        = "qwer1234!@#$"
  app_metadata = jsonencode(
    {
      groups = [
        "developer-team"
      ]
    }
  )
  lifecycle { ignore_changes = [password] }
}
