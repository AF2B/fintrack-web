# The single entry point of the project: a laptop and CI run the same targets.

SHELL := /bin/bash
.DEFAULT_GOAL := help

export PATH := $(CURDIR)/node_modules/.bin:$(PATH)

OSV_SCANNER := ghcr.io/google/osv-scanner:v2.8.1
GITLEAKS    := ghcr.io/gitleaks/gitleaks:v8.30.1
SOURCES     := "src/**/*.purs" "test/**/*.purs"
BUNDLE      := fintrack-site.tar.gz

.PHONY: help install run build bundle preview test lint format format-check docs audit secrets check ci clean

help: ## List the available targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-14s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Install the dependencies exactly as locked
	pnpm install --frozen-lockfile
	spago install

run: ## Start the development server
	spago build
	vite

build: ## Build the site into dist/; needs access to the design system
	spago build
	vite build

bundle: build ## Pack the site in the file that the platform puts in its program
	tar --create --gzip --file $(BUNDLE) --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --directory dist .

preview: build ## Serve the production build
	vite preview

test: ## Run the tests, failing on any warning
	spago test

lint: ## Lint the JavaScript, failing on any warning
	oxlint --deny-warnings

format: ## Format the sources
	purs-tidy format-in-place $(SOURCES)
	prettier --write --log-level warn .

format-check: ## Fail when a file is not formatted
	purs-tidy check $(SOURCES)
	prettier --check .

docs: ## Build the reference of every module
	spago docs

audit: ## Look for known vulnerabilities in the dependencies
	docker run --rm --volume "$(CURDIR):/project:ro" $(OSV_SCANNER) \
		scan source --config /project/osv-scanner.toml --lockfile /project/pnpm-lock.yaml

secrets: ## Look for secrets in the whole history
	docker run --rm --volume "$(CURDIR):/repository:ro" $(GITLEAKS) git --redact --no-banner /repository

check: format-check lint test ## What a change must pass before a push

ci: check docs audit secrets ## Everything the pipelines enforce

clean: ## Remove the build output
	rm -rf dist output generated-docs $(BUNDLE)
