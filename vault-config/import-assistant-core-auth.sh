#!/usr/bin/env bash
set +x
set -euo pipefail

# Stores the assistant core's sign-in secrets: a bcrypt hash of the password
# read from stdin, and a freshly generated cookie signing key. Re-running it
# rotates both and signs out every device.
secret_path="apps/assistant/core"

if [[ -t 0 ]]; then
  printf 'Refusing to read a password from an interactive command argument. Pipe it through stdin instead.\n' >&2
  printf 'Example: pass show <entry> | %s\n' "$0" >&2
  exit 1
fi
command -v htpasswd >/dev/null || { printf 'htpasswd (apache2-utils) is required for bcrypt.\n' >&2; exit 1; }

password=""
IFS= read -r password || [[ -n "$password" ]]
if [[ ${#password} -lt 12 ]]; then
  printf 'Refusing a password shorter than 12 characters.\n' >&2
  exit 1
fi

hash="$(printf '%s\n' "$password" | htpasswd -niBC 12 assistant | cut -d: -f2-)"
unset password
session_key="$(openssl rand -base64 48 | tr -d '\n')"

# Both values go through stdin as JSON, so neither shows up in the process list.
# bcrypt and base64 output need no JSON escaping.
printf '{"auth_password_hash":"%s","session_key":"%s"}' "$hash" "$session_key" \
  | vault kv put -mount=homelab/kv "$secret_path" - >/dev/null
unset hash session_key

vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="Assistant core sign-in: password hash and session signing key" \
  -custom-metadata=origin=generated \
  -custom-metadata=owner=assistant \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at="$(date -u +%Y-%m-%d)" \
  -custom-metadata=scope="assistant-sign-in" \
  "$secret_path" >/dev/null

printf 'Imported the assistant sign-in secrets without printing them.\n'
