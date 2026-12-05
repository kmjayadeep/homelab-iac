#!/usr/bin/env bash
set +x
set -euo pipefail

# Stores a read-only GHCR token (read:packages) as a dockerconfigjson so the
# assistant namespace can pull ghcr.io/kmjayadeep/assistant-web.
secret_path="services/ghcr/assistant-pull"
registry="ghcr.io"
username="${GHCR_USERNAME:-kmjayadeep}"

if [[ -t 0 ]]; then
  printf 'Refusing to read a token from an interactive command argument. Pipe it through stdin instead.\n' >&2
  printf 'Example: pass show <entry> | %s\n' "$0" >&2
  exit 1
fi

token=""
IFS= read -r token || [[ -n "$token" ]]
if [[ -z "$token" ]]; then
  printf 'Refusing to store an empty token.\n' >&2
  exit 1
fi

auth="$(printf '%s:%s' "$username" "$token" | base64 | tr -d '\n')"
unset token

printf '{"auths":{"%s":{"auth":"%s"}}}' "$registry" "$auth" \
  | vault kv put -mount=homelab/kv "$secret_path" dockerconfigjson=- >/dev/null
unset auth

vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="GHCR pull credential for the assistant web image" \
  -custom-metadata=origin=github \
  -custom-metadata=owner=assistant \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$(date -u +%Y-%m-%d)" \
  -custom-metadata=scope="ghcr-read-packages" \
  "$secret_path" >/dev/null

printf 'Imported the assistant GHCR pull credential and metadata without printing its value.\n'
