resource "random_password" "tunnel_secret" {
  length  = 32
  special = false
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "kplian_gateway_tunnel" {
  account_id = var.cloudflare_account_id
  name       = "kplian-gateway-tunnel"
  secret     = random_password.tunnel_secret.result
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "kplian_gateway_config" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel.id

  config {
    ingress_rule {
      hostname = "parameter-internal.kplian.com"
      service  = "http://localhost:3101"
    }
    ingress_rule {
      hostname = "bucket-internal.kplian.com"
      service  = "http://localhost:3102"
    }
    ingress_rule {
      hostname = "warehouse-internal.kplian.com"
      service  = "http://localhost:8081"
    }
    ingress_rule {
      hostname = "access-internal.kplian.com"
      service  = "http://localhost:8001"
    }
    ingress_rule {
      hostname = "crm-internal.kplian.com"
      service  = "http://localhost:8002"
    }
    ingress_rule {
      hostname = "obituary-internal.kplian.com"
      service  = "http://localhost:3000"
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
    "obituary-internal"
  ])

  zone_id = var.cloudflare_zone_id
  name    = each.value
  content = "${cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}

output "tunnel_token" {
  value     = cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel.tunnel_token
  sensitive = true
}
