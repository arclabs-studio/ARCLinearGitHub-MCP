# CLAUDE.md — AI Agent Context

Context for Claude Code and other AI agents working in this repository.

---

## Project Overview

ARCLinearGitHub-MCP is a native Swift Model Context Protocol (MCP) server that
bridges Linear (issue tracking) and GitHub (repository management) for ARC Labs
Studio workflows. Built on `modelcontextprotocol/swift-sdk`, it exposes 21 tools
that mirror the original Python implementation byte-for-byte, so any Claude Code
configuration that pointed at the Python `arc-mcp` can switch to the Swift
binary by only changing the command path.

**Key principle:** the server is multi-tenant. It works with any Linear project
and any GitHub repository in your org. Defaults come from `DEFAULT_PROJECT` and
`DEFAULT_REPO` but every tool accepts an explicit override.

---

## Tech Stack

| Component | Technology |
|---|---|
| Language | Swift 6.2 tools (`.v6` language mode, strict concurrency, `NonisolatedNonsendingByDefault` + `InferIsolatedConformances`) |
| Package manager | Swift Package Manager (multi-target) |
| MCP framework | [`modelcontextprotocol/swift-sdk`](https://github.com/modelcontextprotocol/swift-sdk) 0.12.x |
| Linear API | Hand-rolled GraphQL over `URLSession` + `Codable` |
| GitHub API | Hand-rolled REST over `URLSession` + `Codable` |
| Lifecycle | [`swift-server/swift-service-lifecycle`](https://github.com/swift-server/swift-service-lifecycle) 2.13+ (`ServiceGroup` + `MCPService`) |
| Logging | `swift-log`, bootstrapped to stderr (`StreamLogHandler.standardError`) |
| Tests | [Swift Testing](https://developer.apple.com/documentation/testing) |
| Docs | DocC (`Sources/ARCMCPCore/Documentation.docc`) |

---

## Repository Layout

```
ARCLinearGitHub-MCP/
├── Package.swift
├── Makefile                         lint / format / build / test / docs / run
├── README.md
├── CHANGELOG.md
├── CLAUDE.md                        (this file)
├── ASC.md
├── .swiftlint.yml                   from ARCDevTools
├── .swiftformat                     from ARCDevTools
├── .spi.yml                         Swift Package Index manifest
├── .github/workflows/
│   ├── enforce-gitflow.yml
│   ├── tests.yml
│   └── docs.yml                     dormant until repo goes public
├── Sources/
│   ├── ARCMCPModels/                Codable Sendable entities + errors
│   ├── ARCMCPNetworking/            HTTPClient actor + RetryPolicy
│   ├── ARCMCPValidators/            Branch + commit validators (pure)
│   ├── ARCMCPLinear/                GraphQL client + WorkspaceRegistry
│   ├── ARCMCPGitHub/                REST client + Endpoint enum
│   ├── ARCMCPCore/                  AppDependencies + MCP tool registry
│   ├── ARCMCPMocks/                 StubURLProtocol + AppDependencies.mock
│   └── arc-mcp/                     @main stdio executable
└── Tests/                           one test target per source library
```

The dependency graph (each layer depends only on layers above it):

```
ARCMCPModels  ← ARCMCPNetworking ← ARCMCPLinear  ↘
                                                   ARCMCPCore ← arc-mcp
              ← ARCMCPValidators ← ARCMCPGitHub  ↗
                                  ARCMCPMocks (test-only)
```

---

## Common Commands

```bash
make build-release          # produce .build/release/arc-mcp
make test                   # swift test --no-parallel
make coverage               # tests with code coverage
make lint                   # swiftlint --strict
make format                 # swiftformat --lint (dry run)
make fix                    # swiftformat (apply)
make docs                   # DocC archive at .build/plugins/Swift-DocC/outputs/
```

Tests must run with `--no-parallel` because `StubURLProtocol` keeps its handler
in shared `OSAllocatedUnfairLock` state. The Makefile target already does this.

---

## Environment Variables

| Variable | Required | Description |
|---|---|---|
| `GITHUB_TOKEN` | yes | GitHub Personal Access Token |
| `GITHUB_ORG` | yes | GitHub organisation name |
| `DEFAULT_PROJECT` | yes | Default Linear team key |
| `DEFAULT_REPO` | yes | Default GitHub repository name |
| `LINEAR_API_KEY` | yes* | Single-workspace API key |
| `LINEAR_WORKSPACES` | yes* | JSON `{name: apiKey}` for multi-workspace |
| `LINEAR_API_URL` | no | Override `https://api.linear.app/graphql` |
| `GITHUB_API_URL` | no | Override `https://api.github.com` |
| `REQUEST_TIMEOUT` | no | Defaults to `30` seconds |

\* One of `LINEAR_API_KEY` or `LINEAR_WORKSPACES` must be present.

---

## Launch

Claude Code and Claude Desktop both reach this server through the studio
wrapper at
`~/Developer/ARCLabsStudio/ARCAgentStack/mcp/wrappers/arc-workflow-mcp.sh`.
The wrapper:

1. Resolves `MCP_DIR` (primary: `~/Developer/ARCLabsStudio/MCPs/ARCLinearGitHub-MCP`,
   fallback: `~/Developer/MCPs/ARCLinearGitHub-MCP`).
2. Reads `arclabs.linear.workspaces` (preferred) or the legacy
   `arclabs.linear.api_key` plus `arclabs.github.pat` from macOS Keychain
   via `security find-generic-password`. Bootstrap with
   `scripts/keychain-setup.sh` if either entry is missing.
3. Sources any per-repo `.arc-workflow` override file found by walking
   `PWD` upward — schema is shell, typically just
   `DEFAULT_PROJECT=... DEFAULT_REPO=...`.
4. Exports `GITHUB_ORG`, `DEFAULT_PROJECT`, `DEFAULT_REPO`, and the
   resolved Linear credentials, then `exec`s the Swift binary at
   `$MCP_DIR/.build/release/arc-mcp`.

Rebuild after merging changes that touch the MCP surface:

```bash
make build-release
```

The binary runs `MCPService` inside a `ServiceGroup`. It exits cleanly when
stdin reaches EOF (the client closed the pipe) or on SIGTERM / SIGINT
(graceful shutdown stops the server). Stdout carries JSON-RPC only:
`LoggingSystem` is bootstrapped to stderr before anything else runs, so
never `print` to stdout. Server name, version and instructions live in
`ServerInfo` (`Sources/ARCMCPCore/Server/`); bump `ServerInfo.version`
on every release.

The wrapper does **not** rebuild on its own. If the binary is missing or
out of date relative to a `git pull`, the wrapper still launches the
stale build — restart Claude Code / Claude Desktop after rebuilding so
the new binary is picked up.

The Python `arc_linear_github_mcp.server` launch path has been retired;
the wrapper now execs the Swift binary directly.

---

## MCP Tool Surface

21 tools. The first 19 keep identical names and JSON shape as the legacy
Python server; `linear_create_comment` and `linear_list_comments` are
new in the Swift rewrite.

### Linear (9)

`linear_list_issues`, `linear_get_issue`, `linear_create_issue`,
`linear_update_issue` (now also accepts `description`),
`linear_list_states`, `linear_list_labels`, `linear_list_workspaces`,
`linear_create_comment`, `linear_list_comments`.

### GitHub (6)

`github_list_branches`, `github_create_branch`, `github_list_prs`,
`github_create_pr`, `github_get_pr`, `github_get_default_branch`.

### Workflow (6)

`workflow_start_feature`, `workflow_validate_branch_name`,
`workflow_validate_commit_message`, `workflow_generate_branch_name`,
`workflow_generate_commit_message`, `workflow_get_conventions`.

Schemas are declared in `Sources/ARCMCPCore/Tools/Definitions/`. Handlers
live in `Sources/ARCMCPCore/Tools/Handlers/`. `ToolRegistry.register(on:dependencies:)`
wires `ListTools` + `CallTool` handlers on a `MCP.Server`.

---

## Architecture Notes

### Dependency Injection (Majid microapps)

Every capability is a `@Sendable async` closure on `AppDependencies`. Tools
never see concrete clients — only the typed closures. Two factories:

- `AppDependencies.production(settings:)` — wires the real
  `WorkspaceRegistry` + `GitHubAPIClient` actors, sharing a single `HTTPClient`.
- `AppDependencies.mock(overrides:)` — canned values for tests. Override
  individual closures with the `inout` overrides block.

### Adding a new tool

1. Add a `Tool` descriptor to one of the `*ToolDefinitions.swift` files.
2. Add a handler to the matching `*ToolHandlers.swift` file. Use
   `ArgumentAccess` for typed extraction and `ResponseEnvelope.success/failure`
   for the response shape.
3. If the handler needs new capabilities, add closures on `AppDependencies` and
   wire them in `AppDependencies+Production.swift` and `AppDependencies+Mock.swift`.
4. Cover the dispatcher path in `Tests/ARCMCPCoreTests/ToolRegistryTests.swift`.

### Error envelope

Every tool response is `{ "success": Bool, ... }` with `error: String` on
failure. `ResponseEnvelope.callToolResult(_:)` bridges this `MCP.Value` into a
`CallTool.Result` with the JSON serialised as a text content block and
`structuredContent` set for clients that prefer the typed payload.

---

## ARC Standards

This package follows the studio-wide Swift conventions:

- File headers on every `.swift` file (ARC Labs Studio format).
- 120-char line limit (`.swiftlint.yml`, copied from ARCDevTools).
- `private` extensions for private methods (`MARK:` sections grouping
  public/private attributes, init, public/private functions, conformances).
- No force unwrap (`!`), no force cast (`as!`), no force try (`try!`),
  no completion handlers, no `DispatchQueue.main.async`.
- Swift Testing only — `@Suite`, `@Test`, Arrange-Act-Assert bodies, `makeSUT()`
  factories where helpful.
- Conventional Commits, branches `feature/<issue>-<desc>`, PR template from
  `ARCDevTools/templates/PULL_REQUEST_TEMPLATE.md`.

For the full ARC standards see `~/.claude/CLAUDE.md` (studio root) and the
`ARCKnowledge` package.
