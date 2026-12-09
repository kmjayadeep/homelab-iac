# Terraform owns every rule in the zone's custom WAF phase, so a rule missing here is removed
# on apply. The zone had no custom rules before 2026-12-09, so this ruleset was created here.
resource "cloudflare_ruleset" "zone_custom_waf" {
  provider = cloudflare.dns

  zone_id = local.cboxlab_zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      description = "Block Binnie admin"
      expression  = "(http.host eq \"binnie.cboxlab.com\" and starts_with(http.request.uri.path, \"/admin\"))"
      action      = "block"
      enabled     = true
    },
    {
      # Keeps /ui, /key, /config, /model, /spend, /sso and /a2a off the internet.
      # Disabled while litellm_ui_public is true; set it to false to close the Admin UI.
      description = "LiteLLM API - allow only API paths"
      expression  = "(http.host eq \"${var.litellm_api_hostname}\" and not http.request.uri.path in {${local.litellm_api_paths}})"
      action      = "block"
      enabled     = !var.litellm_ui_public
    },
  ]
}

# Free plan limits: one rule, path-only expression, 10 s period and timeout, IP per colo.
resource "cloudflare_ruleset" "zone_rate_limit" {
  provider = cloudflare.dns

  zone_id = local.cboxlab_zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      description = "LiteLLM API - 50 requests per 10 s per IP"
      expression  = "(http.request.uri.path in {${local.litellm_api_paths}})"
      action      = "block"
      enabled     = true
      ratelimit = {
        characteristics     = ["cf.colo.id", "ip.src"]
        period              = 10
        requests_per_period = 50
        mitigation_timeout  = 10
      }
    },
  ]
}
