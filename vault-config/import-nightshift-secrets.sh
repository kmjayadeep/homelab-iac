#!/usr/bin/env bash
set +x
set -euo pipefail

# Stores Nightshift's secrets. Pipe four lines through stdin:
#   1. the sign-in password (bcrypt-hashed here, never stored)
#   2. a LiteLLM virtual key for Nightshift
#   3. a fine-grained GitHub token for the repositories Nightshift builds
#   4. a read-only GHCR token (read:packages) for ghcr.io/kmjayadeep/nightshift
# A fresh session signing key is generated, so re-running signs out every
# device. The database password comes from `pgctl db create nightshift`.
core_path="apps/nightshift/core"
litellm_path="apps/litellm/nightshift"
github_path="services/github/nightshift"
ghcr_path="services/ghcr/nightshift-pull"
ghcr_username="${GHCR_USERNAME:-kmjayadeep}"

if [[ -t 0 ]]; then
  printf 'Refusing to read secrets from command arguments. Pipe the password, LiteLLM key, GitHub token and GHCR token (one per line) through stdin.\n' >&2
  exit 1
fi
command -v htpasswd >/dev/null || { printf 'htpasswd (apache2-utils) is required for bcrypt.\n' >&2; exit 1; }

umask 077
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

password="" llm_api_key="" github_token="" ghcr_token=""
IFS= read -r password || [[ -n "$password" ]]
IFS= read -r llm_api_key || [[ -n "$llm_api_key" ]]
IFS= read -r github_token || [[ -n "$github_token" ]]
IFS= read -r ghcr_token || [[ -n "$ghcr_token" ]]

if [[ ${#password} -lt 12 ]]; then
  printf 'Refusing a password shorter than 12 characters.\n' >&2
  exit 1
fi
for secret_name in llm_api_key github_token ghcr_token; do
  if [[ -z "${!secret_name}" ]]; then
    printf 'Refusing to store an empty %s.\n' "$secret_name" >&2
    exit 1
  fi
done

printf '%s\n' "$password" | htpasswd -niBC 12 nightshift | cut -d: -f2- | tr -d '\n' >"$work_dir/auth_password_hash"
openssl rand -base64 48 | tr -d '\n' >"$work_dir/session_key"
printf '%s' "$llm_api_key" >"$work_dir/llm_api_key"
printf '%s' "$github_token" >"$work_dir/github_token"
auth="$(printf '%s:%s' "$ghcr_username" "$ghcr_token" | base64 | tr -d '\n')"
printf '{"auths":{"ghcr.io":{"auth":"%s"}}}' "$auth" >"$work_dir/dockerconfigjson"
unset password llm_api_key github_token ghcr_token auth

vault kv put -mount=homelab/kv "$core_path" \
  auth_password_hash=@"$work_dir/auth_password_hash" \
  session_key=@"$work_dir/session_key" >/dev/null
vault kv put -mount=homelab/kv "$litellm_path" api_key=@"$work_dir/llm_api_key" >/dev/null
vault kv put -mount=homelab/kv "$github_path" token=@"$work_dir/github_token" >/dev/null
vault kv put -mount=homelab/kv "$ghcr_path" dockerconfigjson=@"$work_dir/dockerconfigjson" >/dev/null

today="$(date -u +%Y-%m-%d)"
vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="Nightshift sign-in: password hash and session signing key" \
  -custom-metadata=origin=generated \
  -custom-metadata=owner=nightshift \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$today" \
  -custom-metadata=scope="nightshift-sign-in" \
  "$core_path" >/dev/null
vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="LiteLLM virtual key used only by Nightshift" \
  -custom-metadata=origin=litellm \
  -custom-metadata=owner=litellm \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$today" \
  -custom-metadata=scope="litellm-virtual-key;alias=nightshift" \
  "$litellm_path" >/dev/null
vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="Fine-grained GitHub token Nightshift uses for issues, branches, pull requests and merges" \
  -custom-metadata=origin=github \
  -custom-metadata=owner=nightshift \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$today" \
  -custom-metadata=scope="github-fine-grained;contents,issues,pull-requests:write;checks:read" \
  "$github_path" >/dev/null
vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="GHCR pull credential for the Nightshift image" \
  -custom-metadata=origin=github \
  -custom-metadata=owner=nightshift \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$today" \
  -custom-metadata=scope="ghcr-read-packages" \
  "$ghcr_path" >/dev/null

printf 'Imported the Nightshift secrets and metadata without printing them.\n'
