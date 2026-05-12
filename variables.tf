# ========================================
# CLOUDFLARE AUTH
# ========================================
variable "cloudflare_api_token" {
  description = "Cloudflare API Token"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare Account ID"
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID"
  type        = string
}

# ========================================
# DOMAINS
# ========================================
variable "domain" {
  description = "Domain name for the API Gateway"
  type        = string
}

variable "frontend_domain" {
  description = "Domain name for the Web App"
  type        = string
  default     = "app.kplian.com"
}

# ========================================
# ZITADEL
# ========================================
variable "zitadel_issuer" {
  description = "Zitadel authority/issuer URL"
  type        = string
}

variable "zitadel_client_id" {
  description = "Zitadel Client ID (Audience)"
  type        = string
}

# ========================================
# SERVICES
# ========================================
variable "services" {
  description = "Map of microservices and their configurations"
  type = map(object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  }))
}

# ========================================
# FRONTEND CONFIG
# ========================================
variable "repository_name" {
  description = "GitHub repository name"
  type        = string
  default     = "fe-webapp"
}

variable "production_branch" {
  description = "Main branch for production"
  type        = string
  default     = "main"
}
