locals {
  account_id        = "de346322c951eb2e500a79df4f02317f"
  cboxlab_zone_id   = "efad963cb5839dca8c2674cccf34e37d"
  litellm_service   = "http://litellm.litellm.svc.cluster.local:4000"
  titania_cname     = "${var.titania_tunnel_id}.cfargotunnel.com"
  litellm_api_paths = join(" ", [for p in var.litellm_api_allowed_paths : "\"${p}\""])
}

# Imported from the dashboard (imports.tf). Terraform owns the whole ingress list, so a route
# missing here is removed on apply. Keep the catch-all last.
resource "cloudflare_zero_trust_tunnel_cloudflared_config" "titania" {
  account_id = local.account_id
  tunnel_id  = var.titania_tunnel_id
  source     = "cloudflare"

  config = {
    ingress = concat(
      [
        {
          hostname = "binnie.cboxlab.com"
          service  = "http://binnie.binnie.svc.cluster.local:8080"
        },
      ],
      var.publish_litellm_api ? [
        {
          hostname = var.litellm_api_hostname
          service  = local.litellm_service
        },
      ] : [],
      [
        {
          hostname = var.litellm_ui_hostname
          service  = local.litellm_service
          # cloudflared also rejects requests without a valid Access token for this app.
          origin_request = {
            access = {
              required  = true
              team_name = var.zero_trust_team_name
              aud_tag   = [cloudflare_zero_trust_access_application.litellm_ui.aud]
            }
          }
        },
        {
          service = "http_status:404"
        },
      ],
    )
  }
}

resource "cloudflare_dns_record" "litellm_api" {
  count    = var.publish_litellm_api ? 1 : 0
  provider = cloudflare.dns

  zone_id = local.cboxlab_zone_id
  name    = var.litellm_api_hostname
  content = local.titania_cname
  type    = "CNAME"
  ttl     = 1
  proxied = true

  comment = "LiteLLM API via tunnel titania - managed by Terraform"

  depends_on = [cloudflare_zero_trust_tunnel_cloudflared_config.titania]
}

resource "cloudflare_dns_record" "litellm_ui" {
  provider = cloudflare.dns

  zone_id = local.cboxlab_zone_id
  name    = var.litellm_ui_hostname
  content = local.titania_cname
  type    = "CNAME"
  ttl     = 1
  proxied = true

  comment = "LiteLLM Admin UI via tunnel titania, behind Access - managed by Terraform"

  depends_on = [cloudflare_zero_trust_tunnel_cloudflared_config.titania]
}
