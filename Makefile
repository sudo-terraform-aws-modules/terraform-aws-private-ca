.PHONY: help setup fmt validate lint checkov trivy docs test pre-commit

help:
	@grep -E '^[a-zA-Z_-]+:.*?##' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-12s %s\n", $$1, $$2}'

setup: ## Install terraform-docs and pre-commit (requires mise + uv)
	# mise:  https://mise.jdx.dev/installing-mise.html
	# uv:    https://docs.astral.sh/uv/getting-started/installation/
	mise use -g terraform-docs@latest
	uv tool install pre-commit
	# Installs pre-commit, commit-msg, and pre-push hooks
	# (default_install_hook_types in .pre-commit-config.yaml).
	pre-commit install

fmt: ## Run terraform fmt
	terraform fmt -recursive

# The root declares configuration_aliases, which `terraform validate` cannot resolve on
# its own, so the root is validated through each example that calls it.
validate: ## Run terraform validate on the submodule and every example
	@for d in modules/crl-distribution examples/*/; do \
		echo "== $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null && \
		terraform -chdir=$$d validate || exit 1; \
	done

lint: ## Run tflint on the root and the submodule
	tflint --config=$(CURDIR)/.tflint.hcl
	tflint --config=$(CURDIR)/.tflint.hcl --chdir=modules/crl-distribution

checkov: ## Run checkov security scan
	checkov --config-file checkov.yaml -d .

trivy: ## Run trivy misconfiguration scan
	trivy config --severity HIGH,CRITICAL --skip-dirs examples --exit-code 1 .

docs: ## Generate terraform-docs README for the root and the submodule
	terraform-docs markdown table --lockfile=false --output-file README.md --output-mode inject .
	terraform-docs markdown table --lockfile=false --output-file README.md --output-mode inject modules/crl-distribution

test: ## Run unit tests against a mock provider (Terraform 1.7+)
	terraform init -backend=false -input=false
	terraform test

pre-commit: ## Run all pre-commit hooks against all files
	SKIP=no-commit-to-branch pre-commit run --all-files

all: fmt lint checkov trivy ## Run fmt + lint + checkov + trivy
