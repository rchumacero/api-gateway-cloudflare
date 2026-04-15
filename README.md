# Cloudflare API Gateway

This project implements an API Gateway using Cloudflare Workers and Terraform, following a similar structure to the LocalStack AWS API Gateway project.

## Project Structure

- `main.tf`: Provider configuration and DNS setup.
- `variables.tf`: Service configurations (similar to AWS project).
- `workers.tf`: Worker script deployment and environment variable bindings.
- `src/index.js`: The routing logic for the API Gateway.

## How it works

The Cloudflare Worker acts as a reverse proxy. It intercepts requests to the configured domain and routes them to the appropriate backend service based on the path prefix.

### Routing Table

| Path Prefix | Service | Backend URL (Local Default) |
|-------------|---------|-----------------------------|
| `/parameter` | Parameters API | `http://localhost:3101/api` |
| `/bucket`    | Bucket API     | `http://localhost:3102/api/v1` |
| `/products`  | Products API   | `http://164.68.96.88:3103/api` |
| `/production`| Production API | `http://164.68.96.88:3111/api/v1` |
| `/warehouse` | Warehouse API  | `http://localhost:8081/api/v1` |
| `/access`    | Access API     | `http://localhost:8001/api/v1` |
| `/crm`       | CRM API        | `http://localhost:8002/api/v1` |
| `/obituary`  | Obituary API   | `http://localhost:3000/api/v1` |

## Deployment

1. Set your Cloudflare credentials:
   - `export TF_VAR_cloudflare_api_token="your-token"`
   - `export TF_VAR_cloudflare_account_id="your-account-id"`
   - `export TF_VAR_cloudflare_zone_id="your-zone-id"`

2. Initialize and apply:
   ```bash
   terraform init
   terraform apply
   ```
