# Cloudflare API Gateway — KPLIAN

API Gateway de KPLIAN sobre **Cloudflare Workers**, gestionado con **Terraform**. Expone microservicios backend mediante un proxy inverso con autenticación JWT (Zitadel), túneles Zero Trust para desarrollo local/producción y despliegue del frontend en Cloudflare Pages.

## Arquitectura

```
Cliente (webapp / curl)
        │
        ▼
┌───────────────────────────────────────────────────────────┐
│  Cloudflare                                                │
│  ┌─────────────┐   ┌──────────────────┐   ┌─────────────┐ │
│  │ Pages       │   │ Worker (gateway) │   │ Tunnel      │ │
│  │ (frontend)  │   │ JWT + routing    │   │ (cloudflared)│ │
│  └─────────────┘   └────────┬─────────┘   └──────┬──────┘ │
└─────────────────────────────┼────────────────────┼──────────┘
                              │                    │
                              ▼                    ▼
                     Microservicios          localhost / Docker
                     (vía hostname           (desarrollo local
                      interno HTTPS)          o VPS prod)
```

| Módulo | Recurso Terraform | Función |
|--------|-------------------|---------|
| `modules/gateway` | Worker + DNS + ruta | Valida JWT, enruta por prefijo de path, añade `X-User-Id` |
| `modules/tunnel` | Zero Trust Tunnel + CNAMEs | Expone servicios internos sin abrir puertos públicos |
| `modules/frontend` | Cloudflare Pages | Despliega la webapp Next.js desde GitHub |

## Estructura del proyecto

```
.
├── main.tf                    # Orquestación de módulos y outputs
├── variables.tf               # Variables globales (Cloudflare, Zitadel, servicios)
├── terraform.tfvars.example   # Plantilla de credenciales Cloudflare (copiar a terraform.tfvars)
├── local.tfvars.example       # Plantilla de configuración del entorno local
├── src/index.js               # Lógica del Worker: CORS, JWT, routing
├── modules/
│   ├── gateway/main.tf        # Worker script, bindings, DNS y ruta
│   ├── tunnel/main.tf         # Túnel, reglas ingress y registros DNS internos
│   └── frontend/main.tf       # Proyecto Pages, dominio y variables de entorno
├── scripts/import-cloudflare.sh  # Importa recursos existentes al state de Terraform
├── Makefile                   # Comandos de despliegue por entorno
└── ADD_NEW_ROUTE.md           # Guía para añadir un nuevo microservicio
```

## Requisitos previos

- [Terraform](https://www.terraform.io/) >= 1.0
- [cloudflared](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/) (para el túnel local)
- Python 3 (usado por el script de importación)
- Cuenta Cloudflare con permisos sobre Workers, Tunnels, DNS y Pages
- Token de API de Cloudflare, Account ID y Zone ID

## Configuración

### 1. Credenciales Cloudflare (`terraform.tfvars`)

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edita `terraform.tfvars` con tus valores. **No commitear** este archivo (está en `.gitignore`).

```hcl
cloudflare_api_token  = "tu-token"
cloudflare_account_id = "tu-account-id"
cloudflare_zone_id    = "tu-zone-id"
```

Alternativa: exportar como variables de entorno:

```bash
export TF_VAR_cloudflare_api_token="tu-token"
export TF_VAR_cloudflare_account_id="tu-account-id"
export TF_VAR_cloudflare_zone_id="tu-zone-id"
```

### 2. Variables por entorno (`local.tfvars` / `prod.tfvars`)

```bash
cp local.tfvars.example local.tfvars
```

Cada archivo de entorno define:

| Variable | Descripción |
|----------|-------------|
| `domain` | Dominio del API Gateway (ej. `api-dev-local.kplian.com`) |
| `frontend_domain` | Dominio de la webapp (ej. `app-dev-local.kplian.com`) |
| `zitadel_issuer` | URL del issuer de Zitadel |
| `zitadel_client_id` | Client ID (audience) de Zitadel |
| `services` | Mapa de microservicios con `protocol`, `server`, `port` y `path` |

Terraform genera automáticamente los bindings del Worker (`PARAMETER_SERVICE_URL`, `BUCKET_SERVICE_URL`, etc.) a partir del bloque `services`.

## Cómo funciona el Worker

El Worker en `src/index.js` actúa como proxy inverso seguro:

1. Responde preflight CORS (`OPTIONS`)
2. Exige header `Authorization: Bearer <JWT>`
3. Valida el token contra Zitadel (issuer, audience, expiración, firma RS256 vía JWKS)
4. Resuelve el usuario y lo inyecta como `X-User-Id` hacia el backend
5. Enruta por prefijo de path al servicio correspondiente

### Tabla de rutas

| Prefijo | Servicio | Puerto local (túnel) |
|---------|----------|----------------------|
| `/parameter` | Parameters API | `3101` |
| `/bucket` | Bucket API | `3102` |
| `/products` | Products API | `3103` (IP remota en local) |
| `/production` | Production API | `3106` |
| `/warehouse` | Warehouse API | `8081` |
| `/access` | Access API | `8001` |
| `/crm` | CRM API | `8002` |
| `/obituary` | Obituary API | `3000` |
| `/translation` | Translation API | `3105` |

En local, la mayoría de servicios se alcanzan vía hostname interno del túnel (`*-internal-local.kplian.com`). En producción, el túnel apunta a contenedores Docker (`kp-ms-*`).

> Para añadir un microservicio nuevo, sigue la guía en [ADD_NEW_ROUTE.md](./ADD_NEW_ROUTE.md).

## Comandos Make

```bash
make help          # Listar todos los comandos disponibles
```

### Inicialización e importación

| Comando | Descripción |
|---------|-------------|
| `make init` | Inicializar Terraform (`terraform init`) |
| `make import-local` | Importar recursos existentes de Cloudflare al state (workspace `local`) |
| `make import-prod` | Importar recursos existentes de Cloudflare al state (workspace `prod`) |

Usa `import-local` / `import-prod` cuando los recursos ya existen en Cloudflare y quieres sincronizar el state sin recrearlos.

### Entorno local

| Comando | Descripción |
|---------|-------------|
| `make plan-local` | Ver cambios pendientes (workspace `local`) |
| `make apply-local` | Desplegar al entorno local |
| `make tunnel` | Iniciar `cloudflared` con el token del túnel local |
| `make stop` | Destruir recursos del entorno local |

### Entorno producción

| Comando | Descripción |
|---------|-------------|
| `make plan-prod` | Ver cambios pendientes (workspace `prod`) |
| `make apply-prod` | Desplegar a producción |
| `make output-prod` | Obtener el token del túnel para el VPS |
| `make tunnel-prod` | Iniciar túnel de producción (usar con precaución) |
| `make stop-prod` | Destruir recursos de producción |

## Flujo de despliegue

### Primera vez (recursos ya existen en Cloudflare)

```bash
cp terraform.tfvars.example terraform.tfvars   # completar credenciales
cp local.tfvars.example local.tfvars           # completar dominios y Zitadel

make init
make import-local    # sincroniza el state con Cloudflare
make plan-local      # revisar drift
make apply-local     # aplicar solo cambios, sin recrear todo
```

### Desarrollo local con túnel

```bash
make apply-local     # despliega Worker, túnel y DNS
make tunnel          # en otra terminal: conecta cloudflared a tus servicios locales
```

Levanta los microservicios en los puertos configurados en `modules/tunnel/main.tf` (ej. `localhost:3101` para parameter).

### Producción (VPS)

```bash
make apply-prod
make output-prod     # copiar token al VPS
# En el VPS:
cloudflared tunnel --protocol http2 run --token <token>
```

## Workspaces Terraform

El proyecto usa workspaces para aislar entornos:

| Workspace | Var-file | Recursos nombrados |
|-----------|----------|-------------------|
| `local` | `local.tfvars` | `api-gateway-local`, `kplian-tunnel-local`, `kplian-webapp-local` |
| `prod` | `prod.tfvars` | `api-gateway-prod`, `kplian-tunnel-prod`, `kplian-webapp-prod` |

## Verificación

Con el túnel activo y un microservicio levantado:

```bash
curl -H "Authorization: Bearer <jwt-valido>" \
  https://<tu-dominio-api>/parameter/health
```

La respuesta incluirá headers CORS y `X-Debug-User-Id` con el identificador del usuario autenticado.

## Referencias

- [ADD_NEW_ROUTE.md](./ADD_NEW_ROUTE.md) — Pasos para registrar un nuevo microservicio (tfvars, túnel, Worker)
- [Cloudflare Workers](https://developers.cloudflare.com/workers/)
- [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)
