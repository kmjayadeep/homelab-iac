# The tunnel config and the zone's WAF entrypoint rulesets already exist in the dashboard.
# Import them, then check that the plan shows no change to Binnie before the first apply.
import {
  to = cloudflare_zero_trust_tunnel_cloudflared_config.titania
  id = "${local.account_id}/${var.titania_tunnel_id}"
}

import {
  for_each = var.custom_waf_ruleset_id == null ? toset([]) : toset([var.custom_waf_ruleset_id])
  to       = cloudflare_ruleset.zone_custom_waf
  id       = "zones/${local.cboxlab_zone_id}/${each.value}"
}

import {
  for_each = var.rate_limit_ruleset_id == null ? toset([]) : toset([var.rate_limit_ruleset_id])
  to       = cloudflare_ruleset.zone_rate_limit
  id       = "zones/${local.cboxlab_zone_id}/${each.value}"
}

# llm.cboxlab.com was created in the dashboard on 2026-12-09, pointing at titania.
import {
  provider = cloudflare.dns
  to       = cloudflare_dns_record.litellm_api
  id       = "${local.cboxlab_zone_id}/a648297cc14b526f0b3e8f16de8c6b78"
}
