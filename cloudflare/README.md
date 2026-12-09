# cloudflare

R2, DNS, the tunnel `titania`'s routes, zone WAF and rate-limit rules, and the
Access app for the LiteLLM Admin UI. State is local and encrypted with git-crypt.

| File | What |
|---|---|
| `main.tf` | R2 bucket, Baskit DNS |
| `tunnel.tf` | `titania` ingress (Binnie, LiteLLM API, LiteLLM UI) and their DNS records |
| `access.tf` | Access app and owner-only policy for the LiteLLM UI |
| `waf.tf` | Zone custom WAF rules and the rate-limit rule |
| `imports.tf` | Imports of the dashboard-made tunnel config and rulesets |

## Tokens

- `CLOUDFLARE_API_TOKEN` (default provider): R2, plus Account → Cloudflare
  Tunnel: Edit, Access: Apps and Policies: Edit.
- `TF_VAR_cloudflare_dns_api_token` (`dns` alias): Zone → DNS: Edit, plus
  Zone → Zone WAF: Edit for `cboxlab.com`.

## Inputs

Set in `.envrc` as `TF_VAR_*`, never in a committed file:
`titania_tunnel_id`, `custom_waf_ruleset_id`, `rate_limit_ruleset_id` (only if
the zone already has a rate-limit rule), `zero_trust_team_name`,
`access_allowed_email`, `litellm_ui_hostname`, `publish_litellm_api`.

Ruleset IDs, without printing the token:

```sh
for phase in http_request_firewall_custom http_ratelimit; do
  curl -s -H "Authorization: Bearer $TF_VAR_cloudflare_dns_api_token" \
    "https://api.cloudflare.com/client/v4/zones/efad963cb5839dca8c2674cccf34e37d/rulesets/phases/$phase/entrypoint" |
    jq '{phase: "'$phase'", id: .result.id, rules: [.result.rules[]? | {ref, description, expression, action}]}'
done
```

A 404 for `http_ratelimit` means there is no rate-limit ruleset yet; leave
`rate_limit_ruleset_id` unset and Terraform creates it.

## First apply

The tunnel config and the custom WAF ruleset are imported, and Terraform owns
each as a whole. Before applying:

1. `terraform plan -out=tfplan` and read it in full.
2. Binnie's tunnel route and its `/admin` WAF rule must show no change. If they
   do, copy the live `ref`, `description` and `expression` (from the command
   above) into `waf.tf`, and any live `origin_request` settings into
   `tunnel.tf`, until they don't.
3. The Access app and policy are created before the tunnel config changes,
   because the UI route references the app's `aud`.

Rollback: set `publish_litellm_api = false`, or remove the UI route, and apply.
