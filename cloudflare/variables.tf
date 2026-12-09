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
  description = "ID of the zone's existing http_request_firewall_custom entrypoint ruleset, imported before the first apply"
  type        = string
}

variable "rate_limit_ruleset_id" {
  description = "ID of the zone's existing http_ratelimit entrypoint ruleset, if one exists; null creates it"
  type        = string
  default     = null
}

variable "zero_trust_team_name" {
  description = "Zero Trust team name (the <team> in <team>.cloudflareaccess.com)"
  type        = string
}

variable "access_allowed_email" {
  description = "The only email allowed through Cloudflare Access to the LiteLLM Admin UI"
  type        = string
  sensitive   = true
}

variable "litellm_api_hostname" {
  description = "Public hostname for the LiteLLM API, authenticated by a LiteLLM virtual key"
  type        = string
  default     = "llm.cboxlab.com"
}

variable "publish_litellm_api" {
  description = "Whether to route and publish the LiteLLM API hostname; its WAF and rate-limit rules exist either way"
  type        = bool
  default     = false
}

variable "litellm_ui_hostname" {
  description = "Public hostname for the LiteLLM Admin UI, behind Cloudflare Access"
  type        = string
}

variable "litellm_api_allowed_paths" {
  description = "Exact paths allowed on the LiteLLM API hostname; the WAF blocks every other path"
  type        = list(string)
  default     = ["/v1/chat/completions", "/v1/models", "/v1/embeddings"]
}
