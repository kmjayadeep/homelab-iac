#!/usr/bin/env bash
set +x
set -euo pipefail

secret_path="services/github/flux-commit-status"

if [[ -t 0 ]]; then
  printf 'Refusing to read a value from an interactive command argument. Pipe it through stdin instead.\n' >&2
  printf 'Example: pass show <entry> | %s [expires-at YYYY-MM-DD]\n' "$0" >&2
  exit 1
fi

expires_at="${1:-}"

value=""
IFS= read -r value || [[ -n "$value" ]]
if [[ -z "$value" ]]; then
  printf 'Refusing to store an empty value.\n' >&2
  exit 1
fi

printf '%s' "$value" | vault kv put -mount=homelab/kv "$secret_path" token=- >/dev/null
unset value

metadata=(
  -custom-metadata=description="GitHub fine-grained PAT for Flux notification-controller commit statuses"
  -custom-metadata=origin=github
  -custom-metadata=owner=homelab
  -custom-metadata=managed-by=manual
  -custom-metadata=last-rotated-at="$(date -u +%Y-%m-%d)"
  -custom-metadata=scope="repo:kmjayadeep/homelab-k8s;commit-statuses:write"
  -custom-metadata=runbook="homelab-k8s clusters/titania/infra/flux-notifications/github-commit-status.yaml"
)
if [[ -n "$expires_at" ]]; then
  metadata+=(-custom-metadata=expires-at="$expires_at")
fi
vault kv metadata put -mount=homelab/kv "${metadata[@]}" "$secret_path" >/dev/null

printf 'Imported %s and metadata without printing the value.\n' "$secret_path"
