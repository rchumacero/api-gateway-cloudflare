terraform {
  required_version = ">= 1.0"
  
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

# ========================================
# MODULE: TUNNEL
# ========================================
module "tunnel" {
  source = "./modules/tunnel"

  cloudflare_account_id = var.cloudflare_account_id
  cloudflare_zone_id    = var.cloudflare_zone_id
  workspace             = terraform.workspace
}

# ========================================
# MODULE: GATEWAY (Workers)
# ========================================
module "gateway" {
  source = "./modules/gateway"

  cloudflare_account_id = var.cloudflare_account_id
  cloudflare_zone_id    = var.cloudflare_zone_id
  workspace             = terraform.workspace
  domain                = var.domain
  zitadel_issuer        = var.zitadel_issuer
  zitadel_client_id     = var.zitadel_client_id
  services              = var.services
}

# ========================================
# MODULE: FRONTEND (Pages)
# ========================================
module "frontend" {
  source = "./modules/frontend"

  cloudflare_account_id = var.cloudflare_account_id
  cloudflare_zone_id    = var.cloudflare_zone_id
  workspace             = terraform.workspace
  project_name          = "kplian-webapp"
  repository_name       = var.repository_name
  branch                = var.production_branch
  domain                = var.frontend_domain
  
  environment_variables = {
    NEXT_PUBLIC_API_URL          = "https://${var.domain}"
    NODE_VERSION                 = "20"
    NPM_CONFIG_LEGACY_PEER_DEPS  = "true"
    NEXT_TURBO                   = "0"
    ZITADEL_ISSUER               = var.zitadel_issuer
    NEXT_PUBLIC_ZITADEL_ISSUER   = var.zitadel_issuer
    ZITADEL_CLIENT_ID            = var.zitadel_client_id
    AUTH_TRUST_HOST              = "true"
  }
}

output "tunnel_token" {
  value     = module.tunnel.tunnel_token
  sensitive = true
}
