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
    echo "  A Linear API key belongs to one workspace: add one entry per workspace." >&2

    # Start from the stored dict so adding or replacing one workspace keeps the others.
    local json_body="{}"
    if item_exists "$WORKSPACES_SVC"; then
        json_body="$(security find-generic-password -a "$ACCOUNT" -s "$WORKSPACES_SVC" -w)"
        if ! printf '%s' "$json_body" | python3 -c 'import json,sys; assert isinstance(json.load(sys.stdin), dict)' 2>/dev/null; then
            echo "  ! stored $WORKSPACES_SVC is not a JSON object — refusing to overwrite it." >&2
            return 1
        fi
        echo "  Kept unless you replace them: $(printf '%s' "$json_body" | python3 -c 'import json,sys; print(", ".join(sorted(json.load(sys.stdin))) or "none")')" >&2
    fi
    echo "  Enter a workspace name, then its key (input hidden). Blank name to finish." >&2
    echo "" >&2

    local changed=0 name key
    while true; do
        printf "  workspace> " >&2
        IFS= read -r name </dev/tty || break
        [ -z "$name" ] && break
        key="$(read_secret "  API key for $name (lin_api_…): ")"
        if [ -z "$key" ]; then
            echo "  ! empty key — skipped $name" >&2
            continue
        fi
        # Values go through the environment, not argv, so they never show in `ps`.
        json_body="$(printf '%s' "$json_body" | WS_NAME="$name" WS_KEY="$key" python3 -c '
import json, os, sys
workspaces = json.load(sys.stdin)
workspaces[os.environ["WS_NAME"]] = os.environ["WS_KEY"]
print(json.dumps(workspaces, separators=(",", ":")))
')"
        changed=1
        echo "  ✓ $name staged" >&2
    done

    if [ "$changed" -eq 0 ]; then
        echo "  ! no changes — not storing." >&2
        return 1
    fi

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
