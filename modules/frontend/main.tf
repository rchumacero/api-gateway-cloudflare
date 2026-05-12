terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

resource "cloudflare_pages_project" "frontend" {
  account_id        = var.cloudflare_account_id
  name              = "${var.project_name}-${var.workspace}"
  production_branch = var.branch

  build_config {
    build_command   = "cd ../.. && npm install && npx turbo build --filter=web && cd apps/web && npx @cloudflare/next-on-pages"
    destination_dir = ".vercel/output/static"
    root_dir        = "apps/web" # Pointing back to the main app
  }

  source {
    type = "github"
    config {
      owner                         = "rchumacero" # Based on the repo name from metadata
      repo_name                     = var.repository_name
      production_branch             = var.branch
      deployments_enabled           = true
      production_deployment_enabled = true
      preview_deployment_setting    = "all"
    }
  }

  deployment_configs {
    production {
      environment_variables = var.environment_variables
      compatibility_flags   = ["nodejs_compat"]
    }
    preview {
      environment_variables = var.environment_variables
      compatibility_flags   = ["nodejs_compat"]
    }
  }
}

resource "cloudflare_pages_domain" "frontend_domain" {
  account_id   = var.cloudflare_account_id
  project_name = cloudflare_pages_project.frontend.name
  domain       = var.domain

  depends_on = [cloudflare_record.frontend_dns]
}

# DNS record for the frontend (Pages handles this usually, but good to be explicit if using custom domains)
resource "cloudflare_record" "frontend_dns" {
  zone_id         = var.cloudflare_zone_id
  name            = split(".", var.domain)[0] # Extract subdomain
  content         = cloudflare_pages_project.frontend.subdomain
  type            = "CNAME"
  proxied         = true
  allow_overwrite = true
}
