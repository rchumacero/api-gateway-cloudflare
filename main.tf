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
# DNS CONFIGURATION
# ========================================

# record for the API gateway
resource "cloudflare_record" "api_gateway" {
  zone_id = var.cloudflare_zone_id
  name    = split(".", var.domain)[0]
  content = "192.0.2.1" # Dummy IP as Workers will handle the traffic
  type    = "A"
  proxied = true
}

# ========================================
# WORKER CONFIGURATION
# ========================================
# The actual gateway logic is in workers.tf
