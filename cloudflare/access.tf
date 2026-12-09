resource "cloudflare_zero_trust_access_policy" "litellm_ui_owner" {
  account_id = local.account_id
  name       = "LiteLLM UI - owner only"
  decision   = "allow"

  include = [
    {
      email = {
        email = var.access_allowed_email
      }
    },
  ]
}

# The tunnel route for the UI references this app's aud, so the app exists before the route does.
resource "cloudflare_zero_trust_access_application" "litellm_ui" {
  account_id       = local.account_id
  name             = "LiteLLM Admin UI"
  type             = "self_hosted"
  domain           = var.litellm_ui_hostname
  session_duration = "24h"

  destinations = [
    {
      type = "public"
      uri  = var.litellm_ui_hostname
    },
  ]

  policies = [
    {
      id         = cloudflare_zero_trust_access_policy.litellm_ui_owner.id
      precedence = 1
    },
  ]
}
