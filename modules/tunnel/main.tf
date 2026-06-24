terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

resource "random_password" "tunnel_secret" {
  length  = 32
  special = false
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "kplian_gateway_tunnel" {
  account_id = var.cloudflare_account_id
  name       = "kplian-tunnel-${var.workspace}"
  secret     = random_password.tunnel_secret.result
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "kplian_gateway_config" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel.id

  config {
    ingress_rule {
      hostname = "parameter-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-parameter:8001" : "http://localhost:3101"
    }
    ingress_rule {
      hostname = "bucket-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-bucket:8001" : "http://localhost:3102"
    }
    ingress_rule {
      hostname = "warehouse-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-warehouse:3109" : "http://localhost:3109"
    }
    ingress_rule {
      hostname = "access-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-access:8001" : "http://localhost:8001"
    }
    ingress_rule {
      hostname = "crm-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-crm:8001" : "http://localhost:8002"
    }
    ingress_rule {
      hostname = "obituary-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-obituary:3000" : "http://localhost:3000"
    }
    ingress_rule {
      hostname = "storage-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://minio:9000" : "http://localhost:9000"
    }
    ingress_rule {
      hostname = "translation-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-translation:8001" : "http://localhost:3105"
    }
    ingress_rule {
      hostname = "production-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-production:8001" : "http://localhost:3106"
    }
    ingress_rule {
      hostname = "workflow-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-workflow:8001" : "http://localhost:3107"
    }
    ingress_rule {
      hostname = "business-rules-internal-${var.workspace}.kplian.com"
      service  = var.workspace == "prod" ? "http://kp-ms-business-rules:8001" : "http://localhost:3108"
    }
    # Catch-all rule (required)
    ingress_rule {
      service = "http_status:404"
    }
  }
}

# DNS Records for the tunnel
resource "cloudflare_record" "tunnel_records" {
  for_each = toset([
    "parameter-internal",
    "bucket-internal",
    "warehouse-internal",
    "access-internal",
    "crm-internal",
    "obituary-internal",
    "storage",
    "translation-internal",
    "production-internal",
    "workflow-internal",
    "business-rules-internal"
  ])

  zone_id = var.cloudflare_zone_id
  name    = "${each.value}-${var.workspace}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}
