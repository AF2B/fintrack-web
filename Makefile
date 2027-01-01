# The single entry point of the project: a laptop and CI run the same targets.

SHELL := /bin/bash
.DEFAULT_GOAL := help

OSV_SCANNER := ghcr.io/google/osv-scanner:v2.8.1
GITLEAKS    := ghcr.io/gitleaks/gitleaks:v8.30.1
BUNDLE      := fintrack-site.tar.gz

# Where the services answer while the site is developed.
GATEWAY ?= http://127.0.0.1:8080

.PHONY: help install run build bundle preview test test-jvm test-js lint format format-check conventions reflection outdated audit secrets check ci clean

help: ## List the available targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Download the dependencies and the tools
	for alias in cljs test lint fmt; do clojure -P -M:$$alias || exit 1; done
	bb -e nil

run: ## Start the development server; needs access to the design system
	bb -x fintrack.tooling.site/develop :gateway $(GATEWAY)

build: ## Build the site into dist/; needs access to the design system
	bb -x fintrack.tooling.site/build

bundle: build ## Pack the site in the file that the platform puts in its program
	tar --create --gzip --file $(BUNDLE) --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --directory dist .

preview: build ## Serve the production build
	bb -x fintrack.tooling.site/preview :gateway $(GATEWAY)

test: test-jvm test-js ## Run every test, on the JVM and in JavaScript

test-jvm: ## Run the tests on the JVM
	clojure -M:test

test-js: ## Run the tests in JavaScript, and compile the program without a warning
	clojure -M:cljs compile test app
	node target/test.js

lint: ## Lint, failing on any warning
	clojure -M:lint

format: ## Format the sources
	clojure -M:fmt fix

format-check: ## Fail when a file is not formatted
	clojure -M:fmt check

conventions: ## Check the documentation of the public names and the layout
	bb -x borba.tooling.conventions/check

reflection: ## Fail when a call needs reflection
	bb -x borba.tooling.reflection/check

outdated: ## List the dependencies that have a newer version
	clojure -M:outdated

audit: ## Look for known vulnerabilities in the dependencies
	bb -x borba.tooling.sbom/generate
	docker run --rm --volume "$(CURDIR):/project:ro" $(OSV_SCANNER) \
		scan source --config /project/osv-scanner.toml --lockfile /project/target/sbom.cdx.json

secrets: ## Look for secrets in the whole history
	docker run --rm --volume "$(CURDIR):/repository:ro" $(GITLEAKS) git --redact --no-banner /repository

check: format-check lint conventions reflection test ## What a change must pass before a push

ci: check audit secrets ## Everything the pipelines enforce

clean: ## Remove the build output
	rm -rf dist target .cpcache .shadow-cljs $(BUNDLE)
