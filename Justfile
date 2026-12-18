set shell := ["bash", "-euo", "pipefail", "-c"]

# list recipes
default:
	@just --list

# install dependencies
deps:
	pnpm install

alias get-deps := deps

# run static checks without changing files
check:
	pnpm exec biome check scripts src/agent src/client.ts src/commands src/index.ts src/env-document.ts src/record-fill.ts src/redact.ts tests
	pnpm exec tsc -b --pretty false

alias lint := check

# format touched source files
fmt:
	pnpm exec biome check --write scripts src/agent src/client.ts src/commands src/index.ts src/env-document.ts src/record-fill.ts src/redact.ts tests

alias format := fmt
alias fix := fmt

# run tests
test:
	pnpm test

# uses an empty config dir so personal blacklists do not leak into docs
# rewrite docs/agent-safe-api-surface.json from an agent-safe build
api-surface:
	tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT; XDG_CONFIG_HOME="$tmp" DOKPLOY_AGENT_BLACKLIST_PATH= just build-agent-safe
	pnpm exec tsx scripts/api-surface.ts

# render sample macOS approval dialogs to PNGs without showing a window
preview-approval:
	pnpm exec tsx scripts/preview-approval-dialogs.ts

# validate deployment log websocket behavior against live Dokploy
live-deployment-logs:
	bun --conditions=development scripts/live-deployment-logs.ts

# build full cli
build:
	pnpm run build

# build agent-safe cli
build-agent-safe:
	pnpm run build:agent-safe

# install agent-safe cli in ~/.local/bin
install: build-agent-safe
	install_dir="$HOME/.local/share/dokploy-agent"; \
	bin_path="$HOME/.local/bin/dokploy-agent"; \
	rm -rf "$install_dir"; \
	rm -f "$bin_path"; \
	mkdir -p "$install_dir" "$HOME/.local/bin"; \
	cp -R dist "$install_dir/dist"; \
	cp package.json "$install_dir/package.json"; \
	cp pnpm-lock.yaml "$install_dir/pnpm-lock.yaml"; \
	(cd "$install_dir" && pnpm install --prod --frozen-lockfile --ignore-scripts); \
	printf '%s\n' '#!/usr/bin/env bash' 'export DOKPLOY_AGENT_BIN=dokploy-agent' 'exec node "$HOME/.local/share/dokploy-agent/dist/index.js" "$@"' > "$bin_path"; \
	chmod +x "$bin_path"
	@echo "installed $HOME/.local/bin/dokploy-agent"
