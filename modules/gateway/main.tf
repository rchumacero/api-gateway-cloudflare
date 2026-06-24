terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

resource "cloudflare_workers_script" "api_gateway_worker" {
  account_id = var.cloudflare_account_id
  name       = "api-gateway-${var.workspace}"
  content    = file("${path.module}/../../src/index.js")
  module     = true

  dynamic "plain_text_binding" {
    for_each = var.services
    content {
      name = "${upper(replace(plain_text_binding.key, "-", "_"))}_SERVICE_URL"
      text = "${plain_text_binding.value.protocol}://${plain_text_binding.value.server}:${plain_text_binding.value.port}${plain_text_binding.value.path}"
    }
  }

  plain_text_binding {
    name = "ZITADEL_ISSUER"
    text = var.zitadel_issuer
  }

  plain_text_binding {
    name = "ZITADEL_CLIENT_ID"
    text = var.zitadel_client_id
  }
}

# DNS Record for the API Gateway
resource "cloudflare_record" "api_gateway" {
  zone_id = var.cloudflare_zone_id
  name    = var.domain
  content = "192.0.2.1" # Dummy IP for proxied records
  type    = "A"
  proxied = true
}

# Worker Route
resource "cloudflare_workers_route" "api_gateway_route" {
  zone_id     = var.cloudflare_zone_id
  pattern     = "${var.domain}/*"
  script_name = cloudflare_workers_script.api_gateway_worker.name
}
