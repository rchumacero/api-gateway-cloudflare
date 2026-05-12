variable "cloudflare_account_id" { type = string }
variable "cloudflare_zone_id" { type = string }
variable "workspace" { type = string }
variable "domain" { type = string }
variable "zitadel_issuer" { type = string }
variable "zitadel_client_id" { type = string }

variable "services" {
  type = map(object({
    enabled  = bool
    protocol = string
    server   = string
    port     = number
    path     = string
  }))
}
