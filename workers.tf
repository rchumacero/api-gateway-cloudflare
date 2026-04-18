resource "cloudflare_workers_script" "api_gateway_worker" {
  account_id = var.cloudflare_account_id
  name       = "api-gateway"
  content    = file("${path.module}/src/index.js")
  module     = true

  plain_text_binding {
    name = "PARAMETER_SERVICE_URL"
    text = "${var.parameter_service.protocol}://${var.parameter_service.server}:${var.parameter_service.port}${var.parameter_service.path}"
  }

  plain_text_binding {
    name = "BUCKET_SERVICE_URL"
    text = "${var.bucket_service.protocol}://${var.bucket_service.server}:${var.bucket_service.port}${var.bucket_service.path}"
  }

  plain_text_binding {
    name = "PRODUCTS_SERVICE_URL"
    text = "${var.products_service.protocol}://${var.products_service.server}:${var.products_service.port}${var.products_service.path}"
  }

  plain_text_binding {
    name = "PRODUCTION_SERVICE_URL"
    text = "${var.production_service.protocol}://${var.production_service.server}:${var.production_service.port}${var.production_service.path}"
  }

  plain_text_binding {
    name = "WAREHOUSE_SERVICE_URL"
    text = "${var.warehouse_service.protocol}://${var.warehouse_service.server}:${var.warehouse_service.port}${var.warehouse_service.path}"
  }

  plain_text_binding {
    name = "ACCESS_SERVICE_URL"
    text = "${var.access_service.protocol}://${var.access_service.server}:${var.access_service.port}${var.access_service.path}"
  }

  plain_text_binding {
    name = "CRM_SERVICE_URL"
    text = "${var.crm_service.protocol}://${var.crm_service.server}:${var.crm_service.port}${var.crm_service.path}"
  }

  plain_text_binding {
    name = "OBITUARY_SERVICE_URL"
    text = "${var.obituary_service.protocol}://${var.obituary_service.server}:${var.obituary_service.port}${var.obituary_service.path}"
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

# Worker Route
resource "cloudflare_workers_route" "api_gateway_route" {
  zone_id     = var.cloudflare_zone_id
  pattern     = "${var.domain}/*"
  script_name = cloudflare_workers_script.api_gateway_worker.name
}
