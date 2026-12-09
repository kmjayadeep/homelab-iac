locals {
  account_id        = "de346322c951eb2e500a79df4f02317f"
  cboxlab_zone_id   = "efad963cb5839dca8c2674cccf34e37d"
  litellm_api_paths = join(" ", [for p in var.litellm_api_allowed_paths : "\"${p}\""])
}

# Imported from the dashboard (imports.tf). Terraform owns the whole ingress list, so a route
# missing here is removed on apply. Keep the catch-all last.
resource "cloudflare_zero_trust_tunnel_cloudflared_config" "titania" {
  account_id = local.account_id
  tunnel_id  = var.titania_tunnel_id
  source     = "cloudflare"

  config = {
    ingress = [
      {
        hostname = "binnie.cboxlab.com"
        service  = "http://binnie.binnie.svc.cluster.local:8080"
      },
      {
        hostname = var.litellm_api_hostname
        service  = "http://litellm.litellm.svc.cluster.local:4000"
      },
      {
        service = "http_status:404"
      },
    ]
  }

  # The WAF path allowlist must be live before the route opens LiteLLM to the internet.
  depends_on = [cloudflare_ruleset.zone_custom_waf]
}

resource "cloudflare_dns_record" "litellm_api" {
  provider = cloudflare.dns

  zone_id = local.cboxlab_zone_id
  name    = var.litellm_api_hostname
  content = "${var.titania_tunnel_id}.cfargotunnel.com"
  type    = "CNAME"
  ttl     = 1
  proxied = true

  comment = "LiteLLM API via tunnel titania - managed by Terraform"

  depends_on = [cloudflare_zero_trust_tunnel_cloudflared_config.titania]
}
