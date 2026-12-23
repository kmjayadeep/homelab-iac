# cloudflare

R2, DNS, the tunnel `titania`'s routes, and the zone's WAF and rate-limit
rules. State is local and encrypted with git-crypt.

| File | What |
|---|---|
| `main.tf` | R2 bucket |
| `tunnel.tf` | `titania` ingress (Binnie, LiteLLM API, Skarp) and the LiteLLM DNS record |
| `waf.tf` | Zone custom WAF rules and the rate-limit rule |

## Tokens

- `CLOUDFLARE_API_TOKEN` (default provider): R2, plus Account → Cloudflare
  Tunnel: Edit.
- `TF_VAR_cloudflare_dns_api_token` (`dns` alias): Zone → DNS: Edit, plus
  Zone → Zone WAF: Edit for `cboxlab.com`.

## Changes

Terraform owns the whole `titania` ingress list and every rule in the zone's
custom WAF and rate-limit phases: a route or rule added in the dashboard is
removed on the next apply, so add it here instead. Read the full plan before
applying; Binnie's route and `/admin` rule should show no change.

Rollback: remove the LiteLLM route and DNS record, or the Skarp route, from `tunnel.tf` and apply.
While `litellm_ui_public` is true (the default), the LiteLLM Admin UI is
reachable on the API hostname behind LiteLLM's own login. Set it to false and
apply to enforce the API path allowlist and close the UI.
