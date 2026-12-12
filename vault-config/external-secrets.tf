variable "external_secrets_roles" {
  description = "Kubernetes identities and logical KV paths they may read. Map keys are Vault role names."
  type = map(object({
    kubernetes_namespace = string
    service_account_name = optional(string, "external-secrets-vault")
    secret_paths         = set(string)
  }))
  default = {
    actions-runner = {
      kubernetes_namespace = "actions-runner-system"
      secret_paths         = ["services/github/actions-runner"]
    }
    assistant = {
      kubernetes_namespace = "assistant"
      secret_paths = [
        "apps/assistant/core",
        "apps/litellm/assistant",
        "services/ghcr/assistant-pull",
        "services/postgresql/assistant",
      ]
    }
    baskit-firebase = {
      kubernetes_namespace = "baskit"
      service_account_name = "external-secrets-vault-firebase"
      secret_paths         = ["services/firebase/baskit"]
    }
    baskit-runtime = {
      kubernetes_namespace = "baskit"
      service_account_name = "external-secrets-vault-runtime"
      secret_paths = [
        "services/ghcr/baskit-pull",
        "services/object-storage/baskit-backup",
      ]
    }
    binnie = {
      kubernetes_namespace = "binnie"
      secret_paths = [
        "apps/binnie/core",
        "apps/litellm/binnie",
        "services/ghcr/binnie-pull",
        "services/postgresql/assistant",
      ]
    }
    bookorbit = {
      kubernetes_namespace = "bookorbit"
      secret_paths = [
        "apps/bookorbit/core",
        "services/postgresql/bookorbit",
      ]
    }
    beancount = {
      kubernetes_namespace = "beancount"
      secret_paths = [
        "apps/beancount/auth",
        "apps/beancount/git-sync",
      ]
    }
    cert-manager-cloudflare = {
      kubernetes_namespace = "cert-manager"
      secret_paths         = ["services/cloudflare/dns-cboxlab"]
    }
    cloudflared = {
      kubernetes_namespace = "cloudflared"
      secret_paths         = ["services/cloudflare/tunnel-titania"]
    }
    comfyui = {
      kubernetes_namespace = "comfyui"
      secret_paths         = ["apps/gpu-portal/ui-basic-auth"]
    }
    dotbintask = {
      kubernetes_namespace = "dotbintask"
      secret_paths         = ["apps/dotbintask/api"]
    }
    external-dns-cloudflare = {
      kubernetes_namespace = "external-dns"
      secret_paths         = ["services/cloudflare/dns-cboxlab"]
    }
    flux-github-status = {
      kubernetes_namespace = "flux-system"
      service_account_name = "external-secrets-vault-flux-github"
      secret_paths         = ["services/github/flux-commit-status"]
    }
    gpu-portal = {
      kubernetes_namespace = "gpu-portal"
      secret_paths         = ["apps/gpu-portal/ui-basic-auth"]
    }
    glance = {
      kubernetes_namespace = "glance"
      secret_paths = [
        "services/adguard/glance",
        "services/immich/glance",
      ]
    }
    kagent = {
      kubernetes_namespace = "kagent"
      secret_paths = [
        "apps/kagent/ui-basic-auth",
        "apps/litellm/kagent",
        "services/grafana/kagent",
        "services/postgresql/kagent",
        "services/telegram/kagent-bot",
        "services/github/kagent-gitops",
        "services/jellyfin/music-mcp",
        "services/lastfm/music-mcp",
        "services/tmdb/movie-mcp",
        "services/jellyfin/movie-mcp",
        "services/radarr/movie-mcp",
        "apps/valheim-vartha/editor",
        "services/home-assistant/kagent",
      ]
    }
    llm-gateway = {
      kubernetes_namespace = "llm-gateway"
      secret_paths         = ["apps/llm-gateway/core"]
    }
    litellm = {
      kubernetes_namespace = "litellm"
      secret_paths = [
        "apps/litellm/core",
        "services/deepseek/litellm",
        "services/gemini/litellm",
        "services/groq/litellm",
        "services/postgresql/litellm",
      ]
    }
    kserve-localmodel-huggingface = {
      kubernetes_namespace = "kserve-localmodel-jobs"
      service_account_name = "external-secrets-vault-huggingface"
      secret_paths         = ["services/huggingface/model-serving"]
    }
    monitoring-alertmanager = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-alertmanager"
      secret_paths         = ["platform/monitoring/alertmanager"]
    }
    monitoring-grafana = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-grafana"
      secret_paths         = ["platform/monitoring/grafana-admin"]
    }
    monitoring-home-assistant = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-home-assistant"
      secret_paths         = ["services/home-assistant/prometheus"]
    }
    monitoring-loki = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-loki"
      secret_paths         = ["services/object-storage/loki"]
    }
    monitoring-restic = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-restic"
      secret_paths         = ["platform/backup/restic-exporter"]
    }
    monitoring-thanos = {
      kubernetes_namespace = "monitoring"
      service_account_name = "external-secrets-vault-thanos"
      secret_paths         = ["services/object-storage/thanos"]
    }
    nightshift = {
      kubernetes_namespace = "nightshift"
      secret_paths = [
        "apps/litellm/nightshift",
        "apps/nightshift/core",
        "services/ghcr/nightshift-pull",
        "services/github/nightshift",
        "services/postgresql/nightshift",
      ]
    }
    open-webui = {
      kubernetes_namespace = "open-webui"
      secret_paths = [
        "apps/litellm/open-webui",
        "apps/open-webui/core",
      ]
    }
    otpcloud = {
      kubernetes_namespace = "otpcloud"
      secret_paths = [
        "apps/otpcloud/core",
        "services/postgresql/otpcloud",
      ]
    }
    postgres-restore-drill = {
      kubernetes_namespace = "postgres-restore-drill"
      secret_paths         = ["services/object-storage/postgres-restic"]
    }
    psuite = {
      kubernetes_namespace = "psuite"
      secret_paths         = ["apps/psuite/wiki"]
    }
    shoppinglist = {
      kubernetes_namespace = "shoppinglist"
      secret_paths         = ["services/postgresql/shoppinglist"]
    }
    taskplanner = {
      kubernetes_namespace = "taskplanner"
      secret_paths         = ["services/postgresql/taskplanner"]
    }
    torrents = {
      kubernetes_namespace = "torrents"
      secret_paths = [
        "services/vpn/deluge-wireguard",
      ]
    }
    vault-backup-storage = {
      kubernetes_namespace = "vault"
      service_account_name = "external-secrets-vault-backup"
      secret_paths         = ["services/object-storage/vault-backup"]
    }
    wallabag = {
      kubernetes_namespace = "wallabag"
      secret_paths = [
        "apps/wallabag/core",
        "services/postgresql/wallabag",
      ]
    }
    wolf = {
      kubernetes_namespace = "wolf"
      secret_paths         = ["services/tailscale/wolf"]
    }
  }

  validation {
    condition = alltrue(flatten([
      for role in values(var.external_secrets_roles) : [
        for path in role.secret_paths : can(regex("^(apps|services|platform)/[a-z0-9]+(-[a-z0-9]+)*(/[a-z0-9]+(-[a-z0-9]+)*)+$", path))
      ]
    ]))
    error_message = "Secret paths must have at least two lowercase, kebab-case components below apps/, services/, or platform/."
  }
}

resource "vault_policy" "external_secrets" {
  for_each = var.external_secrets_roles

  name = "external-secrets-${each.key}"
  policy = join("\n\n", concat(
    [<<-EOT
      path "auth/token/lookup-self" {
        capabilities = ["read"]
      }
    EOT
    ],
    [
      for secret_path in sort(tolist(each.value.secret_paths)) : <<-EOT
        path "${vault_mount.homelab_kv.path}/data/${secret_path}" {
          capabilities = ["read"]
        }
      EOT
    ]
  ))
}

resource "vault_kubernetes_auth_backend_role" "external_secrets" {
  for_each = var.external_secrets_roles

  backend                          = vault_kubernetes_auth_backend_config.cluster.backend
  role_name                        = each.key
  bound_service_account_names      = [each.value.service_account_name]
  bound_service_account_namespaces = [each.value.kubernetes_namespace]
  token_policies                   = [vault_policy.external_secrets[each.key].name]
  token_no_default_policy          = true
  token_ttl                        = 900
  token_max_ttl                    = 3600
}
