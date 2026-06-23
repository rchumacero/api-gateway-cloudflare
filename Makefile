# Variables
TERRAFORM = $(shell which terraform 2>/dev/null || echo /opt/homebrew/bin/terraform)
CLOUDFLARED = $(shell which cloudflared 2>/dev/null || echo /opt/homebrew/bin/cloudflared)

.PHONY: help init import-local import-prod plan-local apply-local plan-prod apply-prod tunnel stop-local stop-prod

help: ## Mostrar esta ayuda
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

init: ## Inicializar Terraform
	$(TERRAFORM) init

import-local: ## Importar recursos existentes de Cloudflare al state (local)
	@chmod +x scripts/import-cloudflare.sh
	./scripts/import-cloudflare.sh local local.tfvars

import-prod: ## Importar recursos existentes de Cloudflare al state (prod)
	@chmod +x scripts/import-cloudflare.sh
	./scripts/import-cloudflare.sh prod prod.tfvars

# --- ENTORNO LOCAL ---
plan-local: ## Ver cambios para Local
	$(TERRAFORM) workspace select local || $(TERRAFORM) workspace new local
	$(TERRAFORM) plan -var-file="local.tfvars"

apply-local: ## Desplegar Local
	$(TERRAFORM) workspace select local || $(TERRAFORM) workspace new local
	$(TERRAFORM) apply -var-file="local.tfvars" -auto-approve

stop: stop-local ## Alias para eliminar Local
	$(TERRAFORM) workspace select local
	$(TERRAFORM) destroy -var-file="local.tfvars" -auto-approve

# --- ENTORNO PRODUCCIÓN ---
plan-prod: ## Ver cambios para Producción
	$(TERRAFORM) workspace select prod || $(TERRAFORM) workspace new prod
	$(TERRAFORM) plan -var-file="prod.tfvars"

apply-prod: ## Desplegar Producción
	$(TERRAFORM) workspace select prod || $(TERRAFORM) workspace new prod
	$(TERRAFORM) apply -var-file="prod.tfvars" -auto-approve

output-prod: ## Obtener token para el VPS
	@$(TERRAFORM) workspace select prod > /dev/null
	@$(TERRAFORM) output -raw tunnel_token

stop-prod: ## Eliminar Producción
	$(TERRAFORM) workspace select prod
	$(TERRAFORM) destroy -var-file="prod.tfvars" -auto-approve

# --- UTILIDADES ---
tunnel: ## Iniciar túnel LOCAL (forzado a workspace local)
	@$(TERRAFORM) workspace select local > /dev/null; \
	TOKEN=$$($(TERRAFORM) output -raw tunnel_token 2>/dev/null); \
	if [ -z "$$TOKEN" ]; then \
		echo "\033[31mError: tunnel_token local no encontrado. ¿Corriste 'make apply-local'?\033[0m"; \
		exit 1; \
	fi; \
	echo "\033[32mIniciando Túnel Cloudflare LOCAL...\033[0m"; \
	$(CLOUDFLARED) tunnel --protocol http2 run --token $$TOKEN

tunnel-prod: ## Iniciar túnel de PRODUCCIÓN (¡Cuidado!)
	@$(TERRAFORM) workspace select prod > /dev/null; \
	TOKEN=$$($(TERRAFORM) output -raw tunnel_token 2>/dev/null); \
	if [ -z "$$TOKEN" ]; then \
		echo "\033[31mError: tunnel_token prod no encontrado.\033[0m"; \
		exit 1; \
	fi; \
	echo "\033[33mIniciando Túnel Cloudflare PRODUCCIÓN...\033[0m"; \
	$(CLOUDFLARED) tunnel --protocol http2 run --token $$TOKEN
