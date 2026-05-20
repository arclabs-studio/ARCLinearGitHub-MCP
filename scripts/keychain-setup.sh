#!/usr/bin/env bash
#
# keychain-setup.sh
# ARCLinearGitHub-MCP — store secrets in macOS Keychain so the wrapper
# (mcp/wrappers/arc-workflow-mcp.sh) can read them without on-disk .env.
#
# Items managed:
#   arclabs.linear.workspaces   — JSON dict {workspace_name: lin_api_…}  (preferred)
#   arclabs.linear.api_key      — legacy single key (optional fallback)
#   arclabs.github.pat          — GitHub PAT (ghp_…) with repo + read:org
#
# Usage:
#   ./scripts/keychain-setup.sh                  # interactive menu
#   ./scripts/keychain-setup.sh workspaces       # add/update workspaces dict
#   ./scripts/keychain-setup.sh github           # add/update GitHub PAT
#   ./scripts/keychain-setup.sh legacy           # add/update single LINEAR_API_KEY
#   ./scripts/keychain-setup.sh status           # show which items exist (names only)

set -euo pipefail

ACCOUNT="$USER"
WORKSPACES_SVC="arclabs.linear.workspaces"
LEGACY_SVC="arclabs.linear.api_key"
GH_SVC="arclabs.github.pat"

# Read a secret value from the controlling terminal without echoing it.
read_secret() {
    local prompt="$1"
    local var
    printf '%s' "$prompt" >&2
    IFS= read -rs var </dev/tty
    printf '\n' >&2
    printf '%s' "$var"
}

item_exists() {
    security find-generic-password -a "$ACCOUNT" -s "$1" >/dev/null 2>&1
}

store_item() {
    local svc="$1" value="$2" comment="$3"
    security add-generic-password \
        -a "$ACCOUNT" \
        -s "$svc" \
        -D "application password" \
        -j "$comment" \
        -w "$value" \
        -U
}

setup_workspaces() {
    echo "→ Configure arclabs.linear.workspaces (multi-workspace JSON dict)" >&2
    echo "  Enter workspace name=API_KEY pairs, one per line. Blank line to finish." >&2
    echo "  Example: favres=lin_api_xxxxxxxxxxxx" >&2
    echo "" >&2

    local json_body=""
    local first=1
    while true; do
        printf "  pair> " >&2
        IFS= read -r line </dev/tty || break
        [ -z "$line" ] && break
        local name="${line%%=*}"
        local key="${line#*=}"
        if [ -z "$name" ] || [ "$name" = "$line" ] || [ -z "$key" ]; then
            echo "  ! skipped: expected name=lin_api_…" >&2
            continue
        fi
        # Build JSON object incrementally using Python for proper escaping.
        if [ "$first" -eq 1 ]; then
            json_body=$(python3 -c 'import json,sys; print(json.dumps({sys.argv[1]: sys.argv[2]}, separators=(",",":")))' "$name" "$key")
            first=0
        else
            json_body=$(python3 -c '
import json, sys
existing = json.loads(sys.argv[1])
existing[sys.argv[2]] = sys.argv[3]
print(json.dumps(existing, separators=(",",":")))
' "$json_body" "$name" "$key")
        fi
    done

    if [ -z "$json_body" ]; then
        echo "  ! no entries provided — not storing." >&2
        return 1
    fi

    # Validate before storing.
    printf '%s' "$json_body" | python3 -c 'import json,sys; json.load(sys.stdin)' >/dev/null
    store_item "$WORKSPACES_SVC" "$json_body" "ARCLinearGitHub-MCP multi-workspace API keys (JSON dict)"
    local count
    count=$(printf '%s' "$json_body" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')
    echo "✓ stored $WORKSPACES_SVC ($count workspace(s))" >&2
}

setup_legacy() {
    echo "→ Configure arclabs.linear.api_key (legacy single-key fallback)" >&2
    local key
    key="$(read_secret '  Linear API key (lin_api_…): ')"
    if [ -z "$key" ]; then
        echo "  ! empty value — not storing." >&2
        return 1
    fi
    store_item "$LEGACY_SVC" "$key" "ARCLinearGitHub-MCP legacy single Linear API key"
    echo "✓ stored $LEGACY_SVC" >&2
}

setup_github() {
    echo "→ Configure arclabs.github.pat" >&2
    local pat
    pat="$(read_secret '  GitHub PAT (ghp_… or github_pat_…): ')"
    if [ -z "$pat" ]; then
        echo "  ! empty value — not storing." >&2
        return 1
    fi
    store_item "$GH_SVC" "$pat" "ARCLinearGitHub-MCP GitHub Personal Access Token (repo, read:org)"
    echo "✓ stored $GH_SVC" >&2
}

show_status() {
    for svc in "$WORKSPACES_SVC" "$LEGACY_SVC" "$GH_SVC"; do
        if item_exists "$svc"; then
            echo "  ✓ $svc"
        else
            echo "  ✗ $svc (missing)"
        fi
    done
}

case "${1:-menu}" in
    workspaces) setup_workspaces ;;
    legacy)     setup_legacy ;;
    github)     setup_github ;;
    status)     show_status ;;
    menu|"")
        echo "ARCLinearGitHub-MCP — Keychain setup"
        echo ""
        echo "Current state:"
        show_status
        echo ""
        echo "Choose an action:"
        echo "  1) Configure workspaces (multi-workspace, preferred)"
        echo "  2) Configure legacy single Linear API key"
        echo "  3) Configure GitHub PAT"
        echo "  4) Quit"
        printf "> "
        IFS= read -r choice </dev/tty
        case "$choice" in
            1) setup_workspaces ;;
            2) setup_legacy ;;
            3) setup_github ;;
            *) echo "bye" ;;
        esac
        ;;
    *)
        echo "usage: $0 [workspaces|legacy|github|status|menu]" >&2
        exit 2
        ;;
esac
