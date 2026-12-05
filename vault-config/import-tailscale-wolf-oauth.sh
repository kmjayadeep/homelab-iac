#!/usr/bin/env bash
set +x
set -euo pipefail

secret_path="services/tailscale/wolf"

if [[ -t 0 ]]; then
  printf 'Refusing to read a value from an interactive command argument. Pipe it through stdin instead.\n' >&2
  printf 'Example: pass show <entry> | %s\n' "$0" >&2
  exit 1
fi

value=""
IFS= read -r value || [[ -n "$value" ]]
if [[ -z "$value" ]]; then
  printf 'Refusing to store an empty value.\n' >&2
  exit 1
fi
if [[ "$value" != tskey-client-* ]]; then
  printf 'Expected a Tailscale OAuth client secret (tskey-client-...). Nothing stored.\n' >&2
  exit 1
fi

printf '%s' "$value" | vault kv put -mount=homelab/kv "$secret_path" oauth_client_secret=- >/dev/null
unset value

vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="Tailscale OAuth client that issues auth keys for the Wolf sidecar" \
  -custom-metadata=origin=tailscale \
  -custom-metadata=owner=wolf \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$(date -u +%Y-%m-%d)" \
  -custom-metadata=scope="auth_keys:write;tag=tag:wolf" \
  -custom-metadata=runbook="homelab-k8s plans/0037-wolf-remote-play.md" \
  "$secret_path" >/dev/null

printf 'Imported %s and metadata without printing the value.\n' "$secret_path"
