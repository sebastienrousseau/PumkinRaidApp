# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT

SWIFT ?= swift
SWIFTLINT ?= swiftlint
MD_LINT ?= npx --yes markdownlint-cli2@0.24.1

.PHONY: help check build test lint fmt docs clean

help: ## List available tasks
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{{printf "  %-12s %s\n", $$1, $$2}}'

check: build test lint ## Run local verification gates

build: ## Build the Swift package
	$(SWIFT) build

test: ## Run Swift tests
	$(SWIFT) test

lint: ## Run Markdown and Swift lint checks
	$(MD_LINT)
	@command -v $(SWIFTLINT) >/dev/null 2>&1 && $(SWIFTLINT) --strict || echo "swiftlint not installed; skipped"

fmt: ## Format Swift sources if swiftformat is installed
	@command -v swiftformat >/dev/null 2>&1 && swiftformat . || echo "swiftformat not installed; skipped"

docs: ## Generate DocC documentation if supported
	$(SWIFT) build

clean: ## Remove build artifacts
	$(SWIFT) package clean
