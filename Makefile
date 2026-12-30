# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT

SWIFT ?= swift
MD_LINT ?= npx --yes markdownlint-cli2@0.24.1

.PHONY: help check build test coverage lint lint-markdown fmt quality web linux \
	install-check fuzz-replay reproducible hygiene images advisories demo clean

help: ## List available tasks
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

check: hygiene images advisories lint-markdown lint quality coverage install-check fuzz-replay reproducible web ## Run what CI runs on a Mac

build: ## Build the package
	$(SWIFT) build

test: ## Run the tests
	$(SWIFT) test

coverage: ## Run the tests and enforce the coverage floor
	Scripts/check-coverage.sh

lint: ## Check the Swift formatting
	$(SWIFT) format lint --strict --recursive Sources Tests fuzz

lint-markdown: ## Lint the Markdown files
	$(MD_LINT)

fmt: ## Format the Swift sources
	$(SWIFT) format --in-place --recursive Sources Tests fuzz

quality: ## Check assets, translations, engine versions and npm advisories
	Scripts/check-quality-gate.sh

web: ## Build the browser game into Platforms/Web/dist
	cd Platforms/Web && Scripts/build.sh

linux: ## Build the Linux game (needs SDL2)
	$(SWIFT) build --package-path Platforms/Linux -c release --static-swift-stdlib

install-check: ## Run the README's Install commands
	Scripts/check-install.sh

fuzz-replay: ## Replay the committed fuzz corpus
	Scripts/replay-corpus.sh

reproducible: ## Check that the release archive is reproducible
	Scripts/check-reproducible.sh

hygiene: ## Check the README, links, versions, dependencies and image list
	python3 Scripts/check-readme.py
	python3 Scripts/check-links.py
	python3 Scripts/check-version.py
	python3 Scripts/dependency-gate.py
	python3 Scripts/check-dashes.py
	python3 Scripts/check-images.py --offline

images: ## Compare the images on cloudcdn.pro with their sources
	python3 Scripts/check-images.py

advisories: ## Look up advisories for the pinned Swift packages
	python3 Scripts/advisories.py

demo: web ## Record .github/demo.gif from the browser game
	Scripts/render-demo.sh

clean: ## Remove build artifacts
	$(SWIFT) package clean
