#!/usr/bin/env bash
# Importa recursos existentes en Cloudflare al estado de Terraform.
# Uso: ./scripts/import-cloudflare.sh <workspace> <var-file>
# Ejemplo: ./scripts/import-cloudflare.sh local local.tfvars

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

WORKSPACE="${1:?workspace requerido (local|prod)}"
VAR_FILE="${2:?var-file requerido (ej. local.tfvars)}"
TERRAFORM="${TERRAFORM:-$(command -v terraform 2>/dev/null || echo /opt/homebrew/bin/terraform)}"
TFVARS="${ROOT}/terraform.tfvars"

if [[ ! -f "$TFVARS" ]]; then
  echo "Error: no existe terraform.tfvars (copia terraform.tfvars.example)" >&2
  exit 1
fi
if [[ ! -f "$VAR_FILE" ]]; then
  echo "Error: no existe $VAR_FILE" >&2
  exit 1
fi

# --- parsear variables HCL (compatible macOS/Linux) ---
hcl_val() {
  local file="$1" key="$2"
  python3 - "$file" "$key" <<'PY'
import re, sys
path, key = sys.argv[1], sys.argv[2]
for line in open(path):
    m = re.match(rf"^\s*{re.escape(key)}\s*=\s*\"([^\"]*)\"", line)
    if m:
        print(m.group(1))
        break
    m = re.match(rf"^\s*{re.escape(key)}\s*=\s*([^#\s]+)", line)
    if m:
        print(m.group(1).strip())
        break
PY
}

CF_TOKEN="$(hcl_val "$TFVARS" cloudflare_api_token)"
ACCOUNT_ID="$(hcl_val "$TFVARS" cloudflare_account_id)"
ZONE_ID="$(hcl_val "$TFVARS" cloudflare_zone_id)"
DOMAIN="$(hcl_val "$VAR_FILE" domain)"
FRONTEND_DOMAIN="$(hcl_val "$VAR_FILE" frontend_domain)"
TUNNEL_NAME="kplian-tunnel-${WORKSPACE}"
WORKER_NAME="api-gateway-${WORKSPACE}"
PAGES_PROJECT="kplian-webapp-${WORKSPACE}"

TUNNEL_DNS_KEYS=(
  parameter-internal
  bucket-internal
  warehouse-internal
  access-internal
  crm-internal
  obituary-internal
  storage
  translation-internal
  production-internal
)

# --- helpers ---
cf_get() {
  curl -sS -H "Authorization: Bearer ${CF_TOKEN}" "$1"
}

in_state() {
  "$TERRAFORM" state show "$1" >/dev/null 2>&1
}

do_import() {
  local addr="$1" import_id="$2"
  if in_state "$addr"; then
    echo "  [skip] ya en state: $addr"
    return 0
  fi
  echo "  [import] $addr"
  if "$TERRAFORM" import -var-file="$VAR_FILE" "$addr" "$import_id"; then
    echo "  [ok] $addr"
  else
    echo "  [fail] $addr (id: $import_id)" >&2
    return 1
  fi
}

dns_id() {
  local fqdn="$1"
  cf_get "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/dns_records?name=${fqdn}" \
    | python3 -c "import json,sys; d=json.load(sys.stdin); r=d.get('result') or []; print(r[0]['id'] if r else '')"
}

tunnel_id() {
  cf_get "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/cfd_tunnel?name=${TUNNEL_NAME}" \
    | python3 -c "import json,sys; d=json.load(sys.stdin); r=d.get('result') or []; print(r[0]['id'] if r else '')"
}

worker_route_id() {
  local pattern="${DOMAIN}/*"
  cf_get "https://api.cloudflare.com/client/v4/zones/${ZONE_ID}/workers/routes" \
    | python3 -c "
import json,sys
d=json.load(sys.stdin)
pattern=sys.argv[1]
for r in d.get('result') or []:
    if r.get('pattern') == pattern:
        print(r['id'])
        break
" "$pattern"
}

echo "==> Workspace: ${WORKSPACE} | var-file: ${VAR_FILE}"
"$TERRAFORM" workspace select "$WORKSPACE" 2>/dev/null || "$TERRAFORM" workspace new "$WORKSPACE"

TUNNEL_ID="$(tunnel_id)"
if [[ -z "$TUNNEL_ID" ]]; then
  echo "Error: túnel '${TUNNEL_NAME}' no encontrado en Cloudflare" >&2
  exit 1
fi
echo "==> Túnel: ${TUNNEL_NAME} (${TUNNEL_ID})"

FAIL=0

echo "==> Módulo tunnel"
do_import "module.tunnel.cloudflare_zero_trust_tunnel_cloudflared.kplian_gateway_tunnel" \
  "${ACCOUNT_ID}/${TUNNEL_ID}" || FAIL=1
do_import "module.tunnel.cloudflare_zero_trust_tunnel_cloudflared_config.kplian_gateway_config" \
  "${ACCOUNT_ID}/${TUNNEL_ID}" || FAIL=1

for key in "${TUNNEL_DNS_KEYS[@]}"; do
  fqdn="${key}-${WORKSPACE}.kplian.com"
  rid="$(dns_id "$fqdn")"
  if [[ -z "$rid" ]]; then
    echo "  [warn] DNS no encontrado: ${fqdn}" >&2
    continue
  fi
  do_import "module.tunnel.cloudflare_record.tunnel_records[\"${key}\"]" \
    "${ZONE_ID}/${rid}" || FAIL=1
done

echo "==> Módulo gateway"
do_import "module.gateway.cloudflare_workers_script.api_gateway_worker" \
  "${ACCOUNT_ID}/${WORKER_NAME}" || FAIL=1

api_rid="$(dns_id "${DOMAIN}")"
if [[ -n "$api_rid" ]]; then
  do_import "module.gateway.cloudflare_record.api_gateway" "${ZONE_ID}/${api_rid}" || FAIL=1
else
  echo "  [warn] DNS API gateway no encontrado: ${DOMAIN}" >&2
fi

route_id="$(worker_route_id)"
if [[ -n "$route_id" ]]; then
  do_import "module.gateway.cloudflare_workers_route.api_gateway_route" \
    "${ZONE_ID}/${route_id}" || FAIL=1
else
  echo "  [warn] Worker route no encontrada: ${DOMAIN}/*" >&2
fi

echo "==> Módulo frontend"
do_import "module.frontend.cloudflare_pages_project.frontend" \
  "${ACCOUNT_ID}/${PAGES_PROJECT}" || FAIL=1

fe_rid="$(dns_id "${FRONTEND_DOMAIN}")"
if [[ -n "$fe_rid" ]]; then
  do_import "module.frontend.cloudflare_record.frontend_dns" "${ZONE_ID}/${fe_rid}" || FAIL=1
else
  echo "  [warn] DNS frontend no encontrado: ${FRONTEND_DOMAIN}" >&2
fi

do_import "module.frontend.cloudflare_pages_domain.frontend_domain" \
  "${ACCOUNT_ID}/${PAGES_PROJECT}/${FRONTEND_DOMAIN}" || FAIL=1

echo ""
if [[ "$FAIL" -eq 0 ]]; then
  echo "Importación completada. Ejecuta: make plan-local"
else
  echo "Importación terminada con errores. Revisa los mensajes [fail] arriba." >&2
  exit 1
fi
