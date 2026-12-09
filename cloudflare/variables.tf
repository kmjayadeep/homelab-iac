variable "cloudflare_dns_api_token" {
  description = "Cloudflare API token with DNS edit access for cboxlab.com"
  type        = string
  sensitive   = true
}

variable "titania_tunnel_id" {
  description = "ID of the remotely managed Cloudflare Tunnel titania"
  type        = string
}

variable "custom_waf_ruleset_id" {
  description = "ID of the zone's existing http_request_firewall_custom entrypoint ruleset, if one exists; null creates it"
  type        = string
  default     = null
}

variable "rate_limit_ruleset_id" {
  description = "ID of the zone's existing http_ratelimit entrypoint ruleset, if one exists; null creates it"
  type        = string
  default     = null
}

variable "litellm_api_hostname" {
  description = "Public hostname for the LiteLLM API, authenticated by a LiteLLM virtual key"
  type        = string
  default     = "llm.cboxlab.com"
}

variable "litellm_api_allowed_paths" {
  description = "Exact paths allowed on the LiteLLM API hostname; the WAF blocks every other path"
  type        = list(string)
  default     = ["/v1/chat/completions", "/v1/models", "/v1/embeddings"]
}

variable "litellm_ui_public" {
  description = "Leave the LiteLLM Admin UI reachable on the API hostname behind LiteLLM's own login; false enforces the API path allowlist"
  type        = bool
  default     = true
}
