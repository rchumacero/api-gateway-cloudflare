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
  description = "Cloudflare Zone ID where the gateway will be hosted"
  type        = string
}

variable "domain" {
  description = "Domain name for the API Gateway (e.g. api.kplian.com)"
  type        = string
  default     = "api.kplian.local"
}

variable "zitadel_issuer" {
  description = "Zitadel authority/issuer URL"
  type        = string
  default     = "https://dev-zitadel.kplian.com"
}

variable "zitadel_client_id" {
  description = "Zitadel Client ID (Audience)"
  type        = string
  default     = "368738515862683652"
}

# ========================================
# SERVICES CONFIGURATION
# ========================================

variable "parameter_service" {
  description = "Configuration for Parameter service"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "parameter-internal.kplian.com"
    port     = 443
    path     = ""
  }
}

variable "bucket_service" {
  description = "Bucket module configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "bucket-internal.kplian.com"
    port     = 443
    path     = ""
  }
}

variable "products_service" {
  description = "Products service configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "http"
    server   = "164.68.96.88"
    port     = 3103
    path     = "/api"
  }
}

variable "production_service" {
  description = "Production service configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "http"
    server   = "164.68.96.88"
    port     = 3111
    path     = "/api/v1"
  }
}

variable "warehouse_service" {
  description = "Warehouse module configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "warehouse-internal.kplian.com"
    port     = 443
    path     = ""
  }
}

variable "access_service" {
  description = "Access module configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "access-internal.kplian.com"
    port     = 443
    path     = ""
  }
}

variable "crm_service" {
  description = "CRM module configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "crm-internal.kplian.com"
    port     = 443
    path     = ""
  }
}

variable "obituary_service" {
  description = "Obituary module configuration"
  type = object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  })
  default = {
    enabled  = true
    protocol = "https"
    server   = "obituary-internal.kplian.com"
    port     = 443
    path     = ""
  }
}
