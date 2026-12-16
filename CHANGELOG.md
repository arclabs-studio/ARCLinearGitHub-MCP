# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- `github_create_pr` formats the title as `[<TYPE>][<Issue-ID>] <Title>`
  (`[FEATURE][FVRS-145] Add restaurant favorites`), or `[<TYPE>] <Title>`
  when the branch has no issue id. The previous format was
  `<Type>/<Issue-ID>: <Title>`. `workflow_get_conventions` reports the new
  format, and `BranchType.pullRequestPrefix` returns the type in upper case.

## [1.2.0] - 2026-12-09

### Changed

- `arc-mcp` now runs the server as `MCPService` inside a
  `swift-service-lifecycle` `ServiceGroup`. The process exits cleanly on
  stdin EOF or on SIGTERM / SIGINT (graceful shutdown calls
  `Server.stop()`).
- `LoggingSystem` is bootstrapped to stderr at `.info` before anything
  else runs. Stdout carries JSON-RPC only.
- Manifest: `swift-tools-version: 6.2`, `swift-sdk` floor 0.12.1,
  `swift-log` floor 1.14.0, new `swift-service-lifecycle` 2.13.0
  dependency. `NonisolatedNonsendingByDefault` and
  `InferIsolatedConformances` enabled on every target.
- Server identity moves to `ServerInfo`; `serverInfo.version` reports
  `1.2.0` (was a stale hard-coded `1.0.0`). `ServerFactory` builds the
  wired `Server`.
- `.swiftformat` disables `wrapIfStatementBodies` (SwiftFormat 0.64.7
  enabled it by default by mistake).

### Added

- In-memory `Client` ↔ `Server` integration tests (`initialize`,
  `tools/list`, `tools/call`, unknown tool) and `MCPService` shutdown
  tests (graceful shutdown + transport EOF).

## [1.1.0] - 2026-05-29

### Added

- `linear_create_comment` — post a Markdown comment on any Linear issue
  reachable through the configured workspace registry. Unblocks Claude
  Code adding comments to workspaces the human's claude.ai OAuth
  connector doesn't cover (e.g. `FVRS-*`).
- `linear_list_comments` — read recent comments on a Linear issue with a
  `limit` parameter (1..100, default 50). Lets Claude quote / respond to
  existing thread context.
- `description` parameter on `linear_update_issue`. Accepts a full
  Markdown body that replaces the existing one. The Linear GraphQL
  client already supported `description`; this just exposes it through
  the MCP surface.
- `Comment` entity in `ARCMCPModels` and matching DTO + mapping in
  `ARCMCPLinear`. Tool count moves from 19 → 21.

## [1.0.0] - 2026-05-18

Full rewrite from Python (FastMCP + httpx + gql) to Swift 6 (official
`modelcontextprotocol/swift-sdk` 0.12.1 + URLSession). Wire format is
unchanged: identical tool names, request fields and `{success, ...}`
response envelope, so Claude Code configurations only need a
binary-path swap from the Python `arc-mcp` to `.build/release/arc-mcp`.

### Added

- Multi-target Swift Package: `ARCMCPModels`, `ARCMCPNetworking`,
  `ARCMCPValidators`, `ARCMCPLinear`, `ARCMCPGitHub`, `ARCMCPCore`,
  `ARCMCPMocks`, plus the `arc-mcp` executable.
- `AppDependencies` closure-based DI container (Majid microapps
  pattern) with `.production(settings:)` and `.mock` factories.
- DocC catalog for `ARCMCPCore` covering setup, env-var
  configuration, Claude Code registration and programmatic embedding.
- ARC Labs SwiftLint/SwiftFormat configs, Makefile targets (`lint`,
  `format`, `fix`, `build`, `test`, `coverage`, `docs`, `run`).
- 143 Swift Testing tests covering models, networking retries,
  validator parity with the Python regex, GraphQL/REST request shape,
  multi-workspace probing, and tool registry dispatch.

### Removed

- Python implementation under `src/` and `tests/` (preserved on the
  `develop` branch until the Swift build is validated end-to-end).
- `pyproject.toml`, `uv.lock`, `.python-version`, `dist/`, `firebase-debug.log`.

### Migration notes

- Build the new binary: `make build-release` → `.build/release/arc-mcp`.
- Update `~/.claude/mcp-servers.json` to point at the new binary.
- Same env vars as before. `LINEAR_WORKSPACES` JSON behaviour
  unchanged.

## [0.2.0b1] - 2026-05-18

First public beta on PyPI and the Model Context Protocol Registry. Treat as a
preview — interfaces may shift before `0.2.0` stable.

### Added

- Published to PyPI as `arc-linear-github-mcp`; install with
  `uvx --prerelease=allow arc-linear-github-mcp` or pin `==0.2.0b1`.
- `server.json` manifest for submission to the official MCP Registry
  (`io.github.arclabs-studio/arc-linear-github-mcp`).
- `.github/workflows/release.yml` — tag-driven release pipeline with PyPI
  Trusted Publishing (OIDC); pre-release tags ship to TestPyPI only.
- `PUBLISHING.md` documenting the end-to-end release flow.

### Breaking changes (vs. internal `1.x` ARC builds)

- `GITHUB_ORG`, `DEFAULT_PROJECT`, and `DEFAULT_REPO` are now **required**
  environment variables. Missing values produce a Pydantic validation error at
  startup. Previously these defaulted to ARC Labs internal values.

### Changed

- `.env.example` uses generic placeholders instead of org-specific values.
- All source docstrings, comments, and examples use generic placeholders
  (`PROJ-123`, `MYPROJECT`).
- `CLAUDE.md` and `README.md` rewritten for public use.
- FastMCP server name updated to `LinearGitHub-MCP`.
- `pyproject.toml` description, keywords, and `[project.urls]` polished for
  PyPI listing.
- Settings tests use `_env_file=None` to prevent local `.env` contamination.

## [1.3.0] - 2026-02-26

### Added

- Multi-workspace support via `LINEAR_WORKSPACES` environment variable
  - `WorkspaceRegistry` lazily creates and caches clients per workspace
  - Automatic team-key-to-workspace resolution across all workspaces
  - Fully backward compatible with single `LINEAR_API_KEY` setups
- ARC Labs security patterns to `.gitignore`

### Fixed

- CI: Update Claude GitHub Actions workflow permissions to `contents: write`

### Changed

- `LinearClient` now accepts `api_key` directly instead of full `Settings`
- Linear tools use `WorkspaceRegistry` for automatic workspace routing
- Workflow tools updated to work with multi-workspace architecture

## [0.1.0] - 2025-12-22

### Added

- Initial release of ARCLinearGitHub-MCP
- Linear API integration with GraphQL client
  - `linear_list_issues` - List issues from a project
  - `linear_get_issue` - Get issue details
  - `linear_create_issue` - Create new issues
  - `linear_update_issue` - Update existing issues
  - `linear_list_states` - List workflow states
  - `linear_list_labels` - List project labels
- GitHub API integration with REST client
  - `github_list_branches` - List repository branches
  - `github_create_branch` - Create branches with ARC naming
  - `github_list_prs` - List pull requests
  - `github_create_pr` - Create PRs with ARC template
  - `github_get_pr` - Get PR details
  - `github_get_default_branch` - Get default branch
- Workflow automation tools
  - `workflow_start_feature` - Create issue + branch combo
  - `workflow_validate_branch_name` - Validate branch names
  - `workflow_validate_commit_message` - Validate commits
  - `workflow_generate_branch_name` - Generate valid branch names
  - `workflow_generate_commit_message` - Generate valid commits
  - `workflow_get_conventions` - Get naming conventions reference
- ARC Labs naming convention enforcement
  - Branch naming: `<type>/<issue-id>-<description>`
  - Commit messages: `<type>(<scope>): <subject>`
  - PR titles: `<Type>/<Issue-ID>: <Title>`
- Pydantic models for type-safe API interactions
- Comprehensive test suite for validators
- Full documentation with README.md and CLAUDE.md
