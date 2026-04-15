# Variables
TERRAFORM = $(shell which terraform 2>/dev/null || echo /opt/homebrew/bin/terraform)
CLOUDFLARED = $(shell which cloudflared 2>/dev/null || echo /opt/homebrew/bin/cloudflared)

.PHONY: help init plan start stop tunnel

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform
	$(TERRAFORM) init

plan: ## Show infrastructure changes
	$(TERRAFORM) plan

start: ## Apply Terraform configuration (Deploy everything)
	$(TERRAFORM) apply -auto-approve

stop: ## Destroy Terraform configuration (Cleanup)
	$(TERRAFORM) destroy -auto-approve

tunnel: ## Start the Cloudflare Tunnel locally
	@TOKEN=$$(terraform output -raw tunnel_token 2>/dev/null); \
	if [ -z "$$TOKEN" ]; then \
		echo "\033[31mError: tunnel_token not found. Did you run 'make start' already?\033[0m"; \
		exit 1; \
	fi; \
	echo "\033[32mStarting Cloudflare Tunnel...\033[0m"; \
	$(CLOUDFLARED) tunnel run --token $$TOKEN
