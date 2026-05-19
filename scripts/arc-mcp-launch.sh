#!/usr/bin/env bash
#
# arc-mcp-launch.sh
# ARC Labs Studio
#
# Wrapper that loads .env (supports values containing JSON / spaces / quotes)
# then execs the release arc-mcp binary. Used by Claude Code's .mcp.json
# because that schema does not support an `envFile` field.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="$REPO_ROOT/.env"
BIN="$REPO_ROOT/.build/release/arc-mcp"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "arc-mcp-launch: $ENV_FILE not found" >&2
  exit 1
fi

if [[ ! -x "$BIN" ]]; then
  echo "arc-mcp-launch: $BIN missing or not executable. Run 'make build-release' first." >&2
  exit 1
fi

while IFS='=' read -r key value; do
  [[ "$key" =~ ^[[:space:]]*# || -z "$key" ]] && continue
  export "$key=$value"
done < "$ENV_FILE"

exec "$BIN"
