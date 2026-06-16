# Project Launch & Setup Guide: Cloudflare API Gateway

This guide contains the step-by-step instructions to check prerequisites, configure, and launch the **Cloudflare API Gateway** for the KPLIAN microservices stack.

---

## 1. Prerequisites Checklist & Status

We have verified that the necessary tools are installed and available on your local system:

| Prerequisite | Required Version | Installed Version | Status |
| :--- | :--- | :--- | :--- |
| **Terraform** | `>= 1.0` | `1.5.7` | **OK** |
| **Cloudflared CLI** | Any modern version | `2026.3.0` | **OK** |
| **Make** | Any standard version | Standard utility | **OK** |

---

## 2. Environment Configuration

The project requires authentication credentials for Cloudflare to deploy resources such as Workers, Page Projects, and Tunnels.

### Step 2.1: Cloudflare Credentials Configuration
You can supply credentials either via environment variables or by writing them to `terraform.tfvars`.

#### Option A: Using Environment Variables (Recommended for CLI)
Export the following environment variables in your terminal session before running Terraform commands:

```bash
export TF_VAR_cloudflare_api_token="your-cloudflare-api-token"
export TF_VAR_cloudflare_account_id="your-cloudflare-account-id"
export TF_VAR_cloudflare_zone_id="your-cloudflare-zone-id"
```

#### Option B: Using a `terraform.tfvars` file
Create a `terraform.tfvars` file (based on `terraform.tfvars.example`):

```tf
cloudflare_api_token  = "your-cloudflare-api-token"
cloudflare_account_id = "your-cloudflare-account-id"
cloudflare_zone_id    = "your-cloudflare-zone-id"
domain                = "api-dev-local.kplian.com"
```

> [!WARNING]
> Never commit `terraform.tfvars` to source control (Git). It is already included in `.gitignore`.

---

## 3. Launching & Deploying the Project

We use the provided `Makefile` to orchestrate workspace selection and Terraform commands for different environments.

### Step 3.1: Initialize Terraform
Initialize the project to download the Cloudflare provider and modules:

```bash
make init
```
*(Alternative: `terraform init`)*

### Step 3.2: Local Development Environment Setup

1. **Deploy local configurations to Cloudflare (Worker, Tunnel config, and DNS):**
   ```bash
   make apply-local
   ```
   *This command selects/creates the `local` workspace and applies `local.tfvars`.*

2. **Start the Local Cloudflare Tunnel:**
   After the resources are applied, start the tunnel to route local traffic from Cloudflare's edge to your local machine:
   ```bash
   make tunnel
   ```
   *This command fetches the generated tunnel token from the local Terraform state and runs `cloudflared` to expose your local microservices (e.g., `localhost:3101`, `localhost:8001`, `localhost:8002`, etc.) via the configured secure hostnames.*

### Step 3.3: Production Environment Setup

> [!CAUTION]
> Applying production changes will modify live routing configurations and production Cloudflare Pages projects. Make sure your local changes are tested and approved.

1. **Deploy production configuration:**
   ```bash
   make apply-prod
   ```

2. **Start the Production Tunnel (if running on VPS):**
   If you need to run the tunnel manually on the target server/VPS:
   ```bash
   make tunnel-prod
   ```

---

## 4. Port & Route Routing Reference

The API Gateway is configured to proxy request prefixes to local ports (for local development) or Docker service hostnames (for production):

| Path Prefix | Service | Local Target URL | Production Target URL |
| :--- | :--- | :--- | :--- |
| `/parameter` | Parameters API | `http://localhost:3101` | `http://kp-ms-parameter:8001` |
| `/bucket` | Bucket API | `http://localhost:3102` | `http://kp-ms-bucket:8001` |
| `/warehouse` | Warehouse API | `http://localhost:3109` | `http://kp-ms-warehouse:3109` |
| `/access` | Access API | `http://localhost:8001` | `http://kp-ms-access:8001` |
| `/crm` | CRM API | `http://localhost:8002` | `http://kp-ms-crm:8001` |
| `/obituary` | Obituary API | `http://localhost:3000` | `http://kp-ms-obituary:3000` |
| `/translation` | Translation API | `http://localhost:3105` | `http://kp-ms-translation:8001` |
| `/production` | Production API | `http://localhost:3106` | `http://kp-ms-production:8001` |
| `/workflow` | Workflow API | `http://localhost:3107` | `http://kp-ms-workflow:8001` |

---

## 5. Verification

To verify that the gateway is working and routing requests, run a health request to any of the running microservices via the gateway:

```bash
# Example verification check for the access service
curl -k https://api-dev-local.kplian.com/access/health
```
