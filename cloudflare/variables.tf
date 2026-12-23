variable "cloudflare_dns_api_token" {
  description = "Cloudflare API token with DNS edit access for cboxlab.com"
  type        = string
  sensitive   = true
}

variable "litellm_api_hostname" {
  description = "Public hostname for the LiteLLM API, authenticated by a LiteLLM virtual key"
  type        = string
  default     = "llm.cboxlab.com"
}

variable "skarp_hostname" {
  description = "Public hostname for Skarp, behind its own sign-in"
  type        = string
  default     = "skarp.cboxlab.com"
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
