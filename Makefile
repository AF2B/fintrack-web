# The single entry point of the project: a laptop and CI run the same targets.

SHELL := /bin/bash
.DEFAULT_GOAL := help
IMAGE ?= fintrack-web:local

.PHONY: help install run build preview storybook storybook-build test lint typecheck format format-check audit check ci image clean

help: ## List the available targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Install the dependencies exactly as locked
	pnpm install --frozen-lockfile

run: ## Start the development server
	pnpm exec vite

build: ## Build the site into dist/
	pnpm exec vite build

preview: build ## Serve the production build
	pnpm exec vite preview

storybook: ## Open the component showcase
	pnpm exec storybook dev --port 6006

storybook-build: ## Build the component showcase
	pnpm exec storybook build --quiet

test: ## Run the tests
	pnpm exec vitest run

lint: ## Lint, failing on any warning
	pnpm exec oxlint --deny-warnings

typecheck: ## Check the types
	pnpm exec tsc --noEmit

format: ## Format the sources
	pnpm exec prettier --write .

format-check: ## Fail when a file is not formatted
	pnpm exec prettier --check .

audit: ## Look for known vulnerabilities in the dependencies
	pnpm audit --audit-level=high

check: format-check lint typecheck test ## What a change must pass before a push

ci: check audit build storybook-build ## Everything the pipeline enforces

image: build ## Build the container image
	docker build --tag $(IMAGE) .

clean: ## Remove the build output
	rm -rf dist storybook-static
