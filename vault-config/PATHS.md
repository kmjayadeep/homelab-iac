# Vault KV path design

The KV v2 mount is `homelab/kv`. Paths below are logical paths as used by the
Vault CLI and External Secrets; policies add the KV v2 `data/` and `metadata/`
segments internally.

## Rules

1. Name a secret by its owner or issuing system, not by where it is consumed.
2. Reuse one path from multiple policies when consumers intentionally use the
   same credential. Do not copy a value merely to create Kubernetes-specific
   and VM-specific paths.
3. Keep independently rotated or differently scoped credentials in separate KV
   documents under the same owner prefix. For example,
   `services/cloudflare/read-only` and `services/cloudflare/dns-cboxlab` are
   valid distinct identities even if some consumers could technically share a
   token.
4. Similar key names do not imply that credentials are the same. Limited
   duplication is acceptable when it reduces scope or blast radius; accidental
   copies of one credential are not.
5. Use lowercase path components with hyphens. Properties should use stable,
   descriptive names; External Secrets maps them to the key names expected by
   each Kubernetes workload.
6. Store components such as database username and password once. Construct
   consumer-specific values such as connection URLs in the ExternalSecret
   target template or in application configuration.

## Custom metadata

Use KV v2 custom metadata for operational context. Metadata is internal but not
secret: never put tokens, passwords, private identifiers, or credential content
in it.

Required keys:

| Key | Meaning | Format/example |
|---|---|---|
| `description` | Short human-readable purpose | `DNS automation for cboxlab.com` |
| `origin` | System that issued the credential | `cloudflare` |
| `owner` | Accountable application, service, or operator group | `homelab` |
| `managed-by` | How the upstream credential is administered | `manual`, `terraform`, or an operator name |
| `last-rotated-at` | When the upstream credential was last replaced | ISO 8601 date (`YYYY-MM-DD`) or RFC 3339 UTC timestamp |

Optional keys:

| Key | Meaning |
|---|---|
| `expires-at` | Upstream expiry as an ISO 8601 date (`YYYY-MM-DD`), or RFC 3339 UTC timestamp when time matters; omit when it does not expire |
| `imported-at` | Date an existing credential was first imported when its original rotation date is unknown |
| `rotation-due-at` | Planned rotation as an ISO 8601 date or RFC 3339 UTC timestamp |
| `scope` | Concise non-secret permission summary |
| `external-id` | Non-secret identifier used to locate/revoke the upstream credential |
| `origin-url` | Administrative URL for the issuing system; never include embedded credentials or sensitive query parameters |
| `runbook` | Internal documentation reference for rotation and validation |

Do not record consumers in custom metadata because that list becomes stale;
Vault policies and Git declarations are the source of truth for consumers.
Vault automatically tracks KV version creation times, so a separate `created-at`
field is unnecessary.

Example:

```bash
vault kv metadata put -mount=homelab/kv \
  -custom-metadata=description="DNS automation for cboxlab.com" \
  -custom-metadata=origin=cloudflare \
  -custom-metadata=owner=homelab \
  -custom-metadata=managed-by=manual \
  -custom-metadata=last-rotated-at=2026-08-29T00:00:00Z \
  -custom-metadata=scope="zone:cboxlab.com;zone-read;dns-edit" \
  services/cloudflare/dns-cboxlab
```

## Prefix exception: `pgctl`

Policies grant exact paths, with one exception. The `pgctl` AppRole may create
and update `services/postgresql/*` and read its metadata, because new databases
cannot be listed in advance. It cannot read any password. Defined in
`pgctl.tf`.

## Top-level paths

| Prefix | Purpose | Example |
|---|---|---|
| `apps/<app>/<set>` | Secrets owned and rotated with an application | `apps/litellm/core` |
| `services/<service>/<identity>` | Credentials issued by another service, usable by any authorized consumer | `services/postgresql/litellm` |
| `platform/<component>/<set>` | Homelab operational configuration containing secret material | `platform/monitoring/alertmanager` |

There is deliberately no `shared/` prefix. Intentional sharing is represented
by granting multiple narrowly scoped policies access to the same owner-based
path. Separate scoped identities stay grouped under their owner prefix.
Kubernetes namespaces are authentication constraints only and never appear in
KV paths. Vault Enterprise namespaces are not used.

## Canonical credential inventory

This records the paths populated during the completed Kubernetes migration. It
lists property names only, never values.

| Former Kubernetes Secret | Logical Vault path | Properties / treatment |
|---|---|---|
| `actions-runner-secret` | `services/github/actions-runner` | `token`; reuse this path outside Kubernetes only if it is the same GitHub identity |
| `baskit-metrics-firebase` and the Firebase item in `baskit-backup` | `services/firebase/baskit` | `service_account_json`; the source documents were securely verified as identical before consolidation |
| `baskit-backup` object-storage fields | `services/object-storage/baskit-backup` | `endpoint`, `bucket`, `access_key`, `secret_key`, `use_ssl`, and the currently retained `project_id` configuration |
| BookOrbit application keys | `apps/bookorbit/core` | `jwt_secret` and `setup_bootstrap_token` |
| BookOrbit PostgreSQL identity | `services/postgresql/bookorbit` | `password`; host, port, database, and username remain in application configuration |
| Vault Raft snapshot backup | `services/object-storage/vault-backup` | `endpoint`, `bucket`, `region`, `access_key`, and `secret_key`; consumed only by the Vault backup job |
| `ghcr-secret` | `services/ghcr/baskit-pull` | `dockerconfigjson`; ESO maps it to `.dockerconfigjson` and sets the Kubernetes Secret type |
| `ghcr-secret-vault` (binnie) | `services/ghcr/binnie-pull` | `dockerconfigjson`; read-only GHCR pull token for `ghcr.io/kmjayadeep/binnie`, imported with `import-ghcr-binnie-pull.sh` (was `services/ghcr/assistant-pull` until the rename) |
| Assistant PostgreSQL identity | `services/postgresql/assistant` | `password`; created by `pgctl db create assistant` on Helios; host, port, database and username remain in the assistant manifests, which build `DATABASE_URL` for the Go core |
| `fava-auth` | `apps/beancount/auth` | `auth` |
| `fava-ledger-git` | `apps/beancount/git-sync` | `ssh_private_key` (read-only GitLab deploy key; `ssh` in the Kubernetes Secret) |
| `dotbintask-secret` | `apps/dotbintask/api` | `tokens` |
| `glance-secret` AdGuard item | `services/adguard/glance` | `password` or token issued for Glance |
| `glance-secret` Immich item | `services/immich/glance` | `api_key` issued for Glance |
| LLM gateway client API keys | `apps/llm-gateway/core` | `api_key`; Envoy Gateway validates this key for the stable OpenAI-compatible endpoint |
| Binnie sign-in | `apps/binnie/core` | `auth_password_hash` (bcrypt of the single user's password) and `session_key` (random, signs session cookies); imported with `import-binnie-core-auth.sh` (was `apps/assistant/core`) |
| LiteLLM Binnie virtual key | `apps/litellm/binnie` | `api_key`; LiteLLM virtual key (alias `assistant`, created before the rename) used only by Binnie; imported with `import-litellm-binnie-key.sh` (was `apps/litellm/assistant`) |
| Nightshift sign-in | `apps/nightshift/core` | `auth_password_hash` (bcrypt of the single user's password) and `session_key` (random, signs session cookies); imported with `import-nightshift-secrets.sh` |
| LiteLLM Nightshift virtual key | `apps/litellm/nightshift` | `api_key`; LiteLLM virtual key (alias `nightshift`) used only by Nightshift, for its planner calls and the Pi sessions it runs; imported with `import-nightshift-secrets.sh` |
| GitHub token for Nightshift | `services/github/nightshift` | `token`; fine-grained PAT limited to the repositories Nightshift builds, with Contents, Issues and Pull requests read/write and Checks read. Only the core process holds it; the Pi runner never gets it. Imported with `import-nightshift-secrets.sh` |
| `ghcr-secret-vault` (nightshift) | `services/ghcr/nightshift-pull` | `dockerconfigjson`; read-only GHCR pull token for `ghcr.io/kmjayadeep/nightshift`, imported with `import-nightshift-secrets.sh` |
| Nightshift PostgreSQL identity | `services/postgresql/nightshift` | `password`; created by `pgctl db create nightshift` on Helios; host, port, database and username remain in the nightshift manifests, which build `DATABASE_URL` |
| LiteLLM Open WebUI virtual key | `apps/litellm/open-webui` | `api_key`; model-scoped LiteLLM virtual key used only by Open WebUI, never the LiteLLM master key |
| Google Gemini API key for LiteLLM | `services/gemini/litellm` | `api_key`; Gemini API key that LiteLLM maps to `GEMINI_API_KEY` for the `gemini/` provider entries (embeddings for kagent memory) |
| Groq API key for LiteLLM | `services/groq/litellm` | `api_key`; Groq API key that LiteLLM maps to `GROQ_API_KEY` for the `whisper` entry (`groq/whisper-large-v3`, Binnie voice input); imported with `import-groq-litellm-key.sh` |
| DeepSeek API key for LiteLLM | `services/deepseek/litellm` | `api_key`; DeepSeek platform key that LiteLLM maps to `DEEPSEEK_API_KEY` for the Git-managed `deepseek/` entries (`deepseek-v4-flash`, `deepseek-v4-pro`); previously held only in LiteLLM's database |
| GPU portal UI basic auth | `apps/gpu-portal/ui-basic-auth` | `username`, `password`; HTTP basic-auth credential for the GPU portal, imagine and ComfyUI Ingresses; External Secrets renders the htpasswd Secret in `gpu-portal` and `comfyui` (homelab-k8s plan 0030) |
| kagent UI basic auth | `apps/kagent/ui-basic-auth` | `username`, `password`; HTTP basic-auth credential for the kagent UI Ingress; External Secrets renders the htpasswd Secret from them (homelab-k8s plan 0019 follow-up) |
| LiteLLM kagent virtual key | `apps/litellm/kagent` | `api_key`; LiteLLM virtual key (alias `kagent`) used only by kagent; the model is chosen in kagent's `ModelConfig`, not by key scope (homelab-k8s plan 0019) |
| Grafana service-account token for kagent | `services/grafana/kagent` | `token`; Viewer-role Grafana service account used by the Grafana MCP server in the `kagent` namespace (homelab-k8s plan 0020) |
| kagent PostgreSQL identity | `services/postgresql/kagent` | `password`; host, port, database and username remain in the kagent manifests (homelab-k8s plan 0020) |
| Telegram bot token for kagent | `services/telegram/kagent-bot` | `token` and `chat_id`; BotFather token of the bot that fronts the kagent SRE agent and the operator chat that may use it and receives alert investigations (homelab-k8s plan 0020 phase 4) |
| Tailscale OAuth client for Wolf | `services/tailscale/wolf` | `oauth_client_secret`; Tailscale OAuth client allowed only to issue auth keys for `tag:wolf`. External Secrets renders it as `TS_AUTHKEY` for the Tailscale sidecar in the `wolf` namespace, which joins the tailnet as `wolf` for remote play and friends (homelab-k8s plan 0037) |
| GitHub PAT for Flux commit statuses | `services/github/flux-commit-status` | `token`; fine-grained PAT limited to `homelab-k8s` with only "Commit statuses: read and write", used by Flux notification-controller in `flux-system` to post the `flux/titania` status on `main` commits |
| GitHub App for the kagent GitOps agent | `services/github/kagent-gitops` | `app_id`, `installation_id`, `private_key`; GitHub App installed on `homelab-k8s` only, used by the GitHub MCP server in `kagent` to read the repo and open branches and pull requests; never merges (homelab-k8s plan 0021) |
| Jellyfin API key for music-mcp | `services/jellyfin/music-mcp` | `api_key`; Jellyfin API key used only by the music-mcp server in `kagent` for read-only library queries. Jellyfin keys are not scoped, so the server calls GET endpoints only and the key never reaches the model (homelab-k8s plan 0026) |
| Last.fm API key for music-mcp | `services/lastfm/music-mcp` | `api_key`; Last.fm API account key used by the music-mcp server for public read methods (similar artists and tracks); no shared secret stored (homelab-k8s plan 0026) |
| TMDB API key for movie-mcp | `services/tmdb/movie-mcp` | `api_key`; TMDB API v3 key used by the movie-mcp server in `kagent` for catalogue reads (recommendations, discover, details) (homelab-k8s plan 0027) |
| Jellyfin API key for movie-mcp | `services/jellyfin/movie-mcp` | `api_key`; Jellyfin API key used only by the movie-mcp server in `kagent` to read the movie library and watch state. Jellyfin keys are not scoped, so the server calls GET endpoints only and the key never reaches the model (homelab-k8s plan 0027) |
| Radarr API key for movie-mcp | `services/radarr/movie-mcp` | `api_key`; copy of the Radarr API key, used only by the movie-mcp server in `kagent` to read which movies are already added. Radarr has one admin key, so the server calls GET endpoints only and the key never reaches the model (homelab-k8s plan 0027) |
| Home Assistant token for kagent | `services/home-assistant/kagent` | `token`; long-lived token of the non-admin, local-only HA user `kagent`, used by the kagent `home` agent's MCP connection and the `home-briefing-note` CronJob. HA tokens are not scoped; what the model can do is limited by HA's Assist API and exposed entities (homelab-k8s plan 0031) |
| Home Assistant token for Prometheus | `services/home-assistant/prometheus` | `token`; second long-lived token of the same HA user `kagent`, mounted into Prometheus to scrape `/api/prometheus` (homelab-k8s plan 0031) |
| Valheim Vartha editor token | `apps/valheim-vartha/editor` | `token`; bearer token the nomap Valheim dashboard accepts on `POST /api/edition`; the kagent `vartha-editor` CronJob publishes each edition with it. The same value is in the `valheim-nomap` Ansible vault (`vault_valheim_dashboard_editor_token`), which configures the dashboard |
| Open WebUI application secret | `apps/open-webui/core` | `webui_secret_key`; stable random key used to sign sessions and encrypt application data |
| Hugging Face model-serving identity | `services/huggingface/model-serving` | `token`; ESO maps it to `HF_TOKEN` in each authorized workload namespace |
| `otpcloud-secret` application item | `apps/otpcloud/core` | `app_key` |
| `otpcloud-secret` database item | `services/postgresql/otpcloud` | `connection_string`; splitting it into canonical components is optional follow-up work |
| `psuite-wiki-creds` | `apps/psuite/wiki` | `creds` |
| `psuite-restic-creds` | `services/object-storage/psuite-restic` | repository, access key, secret key, and Restic password |
| `postgres-restic` | `services/object-storage/postgres-restic` | `repository`, `access_key`, `secret_key`, and `restic_password`; read-only R2 token for the restore drill, imported by `cloudflare/import-postgres-restic-reader.sh` |
| `shoppinglist-config` | `services/postgresql/shoppinglist` | `password`; non-secret connection components remain in application configuration |
| `taskplanner-config` | `services/postgresql/taskplanner` | `password`; non-secret connection components remain in application configuration |
| `wg-config` | `services/vpn/deluge-wireguard` | WireGuard configuration document |
| `wallabag-config` | `apps/wallabag/core` | Symfony application secret |
| Wallabag PostgreSQL identity | `services/postgresql/wallabag` | `password`; host, port, database, and username remain in application configuration |
| Cloudflare Tunnel connector token | `services/cloudflare/tunnel-titania` | `token`; connector token of the remotely managed tunnel `titania` that publishes `binnie.cboxlab.com`; read by `cloudflared` in the `cloudflared` namespace; imported with `import-cloudflared-tunnel-token.sh` |
| cert-manager and external-dns Cloudflare Secrets | `services/cloudflare/dns-cboxlab` | `api_token`; both consumers intentionally share this zone-scoped identity; future identities remain under `services/cloudflare/` |
| `grafana-creds` | `platform/monitoring/grafana-admin` | admin username and password |
| `alertmanager-config` | `platform/monitoring/alertmanager` | configuration document; split receiver credentials later when supported cleanly |
| `loki-minio-creds` | `services/object-storage/loki` | access key and secret key |
| `thanos-s3` | `services/object-storage/thanos` | `config`; ESO maps the configuration document to `objstore.yml` |
| `restic-config` | `platform/backup/restic-exporter` | configuration document; split backend identities into `services/object-storage/...` when practical |

Known inventory exceptions:

- `k8s-ai-sre` references `k8s-ai-sre-env`, but no Secret declaration or live
  Secret was found. Identify its owner and properties before creating it.
- The inactive, unreferenced Psuite Restic credential was preserved at
  `services/object-storage/psuite-restic`; no Kubernetes access role was added.

The wildcard TLS Secret `cosmos-cboxlab-cert` is generated by cert-manager and
is not migrated to Vault/ESO. Keeping certificate issuance outside ESO avoids a
Vault/ingress bootstrap cycle.

## Example consumer policy input

A Kubernetes workload can read multiple owner-based paths without combining or
duplicating their values:

```hcl
external_secrets_roles = {
  litellm = {
    kubernetes_namespace = "litellm"
    secret_paths = [
      "apps/litellm/core",
      "services/postgresql/litellm",
    ]
  }
}
```

A VM receives a separate policy and authenticates through its own Vault auth
method, but that policy names the same logical paths. Access is shared; secret
storage is not duplicated.
