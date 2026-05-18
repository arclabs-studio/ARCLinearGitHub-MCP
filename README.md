# LinearGitHub-MCP

[![Python](https://img.shields.io/badge/Python-3.12+-blue.svg)](https://python.org)
[![MCP](https://img.shields.io/badge/MCP-FastMCP-green.svg)](https://modelcontextprotocol.io)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Status](https://img.shields.io/badge/Status-Beta-orange.svg)](#)

MCP Server that integrates Linear and GitHub for seamless development workflows.

- **Multi-Project Support** - Works with any Linear workspace and GitHub repository
- **Convention Enforcement** - Automatic branch, commit, and PR naming validation
- **Workflow Automation** - Create issues and branches in one command
- **AI-Native** - Designed for Claude Desktop and Claude Code integration

> **Positioning.** This is a complementary orchestration + naming-standards
> layer on top of the official Linear and GitHub MCPs. It is not a replacement
> for them — it adds the cross-API tools (e.g. `workflow_start_feature`) and
> the team-convention validators that the standalone MCPs cannot provide on
> their own. Fork [`src/arc_linear_github_mcp/config/standards.py`](src/arc_linear_github_mcp/config/standards.py)
> to adopt your own branch, commit, and PR conventions.

---

## Overview

LinearGitHub-MCP is a Model Context Protocol (MCP) Server that bridges Linear (issue tracking) and GitHub (repository management). It enables AI assistants like Claude to manage your development workflow while enforcing consistent naming conventions.

### Key Capabilities

- **Linear Integration**: Create, list, update, and search issues across any workspace
- **GitHub Integration**: Manage branches and pull requests with proper naming
- **Workflow Automation**: Combined tools for end-to-end feature development
- **Naming Validation**: Ensure branch names and commit messages follow Conventional Commits standards
- **Multi-Project**: Dynamically work with any project without reconfiguration

---

## Requirements

| Requirement | Version |
|-------------|---------|
| Python | 3.12+ |
| uv | Latest |
| Linear API Key | `lin_api_*` |
| GitHub Token | `ghp_*` with repo access |

---

## Installation

> **Beta status.** `0.2.0b1` is a public beta. The package is published as a
> [PEP 440 pre-release](https://peps.python.org/pep-0440/#pre-releases), so a
> bare `pip install arc-linear-github-mcp` will **not** pick it up — pin the
> version explicitly or pass `--pre`. See [Beta-pinned install](#beta-pinned-install).
> File feedback at [GitHub Issues](https://github.com/arclabs-studio/ARCLinearGitHub-MCP/issues).

### Quick install (recommended)

The server ships as a Python package on PyPI. The cleanest way to run it is via
[`uvx`](https://docs.astral.sh/uv/concepts/tools/), which downloads the package
into an isolated environment on first use — no clone, no virtualenv, no path
hardcoding.

#### Claude Desktop

Edit `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS)
or `%APPDATA%\Claude\claude_desktop_config.json` (Windows):

```json
{
  "mcpServers": {
    "linear-github": {
      "command": "uvx",
      "args": ["--prerelease=allow", "arc-linear-github-mcp"],
      "env": {
        "LINEAR_API_KEY": "lin_api_xxxxxxxxxxxxx",
        "GITHUB_TOKEN": "ghp_xxxxxxxxxxxxx",
        "GITHUB_ORG": "your-github-org",
        "DEFAULT_PROJECT": "PROJ",
        "DEFAULT_REPO": "your-repo-name"
      }
    }
  }
}
```

Restart Claude Desktop. The Linear and GitHub tools will appear in the tools
panel.

#### Claude Code

```bash
claude mcp add linear-github \
  --env LINEAR_API_KEY=lin_api_xxxxxxxxxxxxx \
  --env GITHUB_TOKEN=ghp_xxxxxxxxxxxxx \
  --env GITHUB_ORG=your-github-org \
  --env DEFAULT_PROJECT=PROJ \
  --env DEFAULT_REPO=your-repo-name \
  -- uvx --prerelease=allow arc-linear-github-mcp
```

#### Cursor

Edit `~/.cursor/mcp.json` (or use the in-app MCP settings):

```json
{
  "mcpServers": {
    "linear-github": {
      "command": "uvx",
      "args": ["--prerelease=allow", "arc-linear-github-mcp"],
      "env": {
        "LINEAR_API_KEY": "lin_api_xxxxxxxxxxxxx",
        "GITHUB_TOKEN": "ghp_xxxxxxxxxxxxx",
        "GITHUB_ORG": "your-github-org",
        "DEFAULT_PROJECT": "PROJ",
        "DEFAULT_REPO": "your-repo-name"
      }
    }
  }
}
```

> **Required env vars.** `LINEAR_API_KEY`, `GITHUB_TOKEN`, `GITHUB_ORG`,
> `DEFAULT_PROJECT`, and `DEFAULT_REPO` are all required. The server fails fast
> at startup with a clear Pydantic error if any are missing. `LINEAR_WORKSPACES`
> is optional and enables multi-workspace routing.

### Beta-pinned install

While `0.2.0b1` is a pre-release, drop `--prerelease=allow` from your client
config only if you pin the version:

```bash
# pin to the exact beta
uvx arc-linear-github-mcp==0.2.0b1

# or, with pipx
pipx install --pip-args="--pre" arc-linear-github-mcp
```

Once `0.2.0` (stable) ships, `uvx arc-linear-github-mcp` will Just Work without
any flag.

### From source (contributors)

```bash
git clone https://github.com/arclabs-studio/ARCLinearGitHub-MCP.git
cd ARCLinearGitHub-MCP
uv sync
cp .env.example .env  # fill in credentials
uv run arc-mcp        # or: uv run mcp dev src/arc_linear_github_mcp/server.py
```

Point Claude Desktop at the local checkout:

```json
{
  "mcpServers": {
    "linear-github": {
      "command": "/absolute/path/to/ARCLinearGitHub-MCP/.venv/bin/arc-mcp",
      "cwd": "/absolute/path/to/ARCLinearGitHub-MCP"
    }
  }
}
```

---

## Usage

### Multi-Project Configuration

The MCP is designed to work with **any Linear project and GitHub repository**. You have two ways to specify which project to use:

#### Option 1: Environment Defaults

Set `DEFAULT_PROJECT` and `DEFAULT_REPO` in your `.env` file. All tools will use these when no explicit project is provided.

```bash
# For an iOS project
DEFAULT_PROJECT=MYAPP
DEFAULT_REPO=my-ios-app

# For internal tools
DEFAULT_PROJECT=TOOLS
DEFAULT_REPO=internal-tools
```

#### Option 2: Explicit Parameters

Pass `project` and `repo` parameters to any tool to work with a specific project, regardless of defaults.

```
# List issues from a different project
linear_list_issues(project="WEBDEV")

# Create branch in a different repo
github_create_branch(repo="company-website", branch_name="feature/WEB-1-homepage")
```

---

## Use Cases

### Use Case 1: Starting a New Feature

**Scenario**: You're starting work on a new feature and need to create a Linear issue and matching GitHub branch.

**With Claude**:
```
"Start a new feature called 'User Authentication' for the MYAPP project"
```

**What happens**:
1. Creates a Linear issue titled "User Authentication" in MYAPP
2. Creates a GitHub branch `feature/MYAPP-XXX-user-authentication`
3. Returns next steps for local checkout

**Manual tool call**:
```python
workflow_start_feature(
    title="User Authentication",
    description="Implement OAuth2 login flow",
    project="MYAPP",
    repo="my-app",
    priority=2
)
```

---

### Use Case 2: Working Across Multiple Projects

**Scenario**: You manage several projects (iOS app, web app, internal tools) and need to switch between them.

**With Claude**:
```
"Show me all in-progress issues for the WEBDEV project"
"Now create a bugfix branch for TOOLS-42 in the internal-tools repo"
```

**What happens**:
- Each command targets the specified project/repo
- No need to change environment variables
- Works seamlessly in a single conversation

**Tool calls**:
```python
# List issues from web project
linear_list_issues(project="WEBDEV", state="In Progress")

# Create branch in tools repo
github_create_branch(
    repo="internal-tools",
    branch_name="bugfix/TOOLS-42-fix-sync-issue"
)
```

---

### Use Case 3: Validating Branch Names and Commits

**Scenario**: You want to ensure your branch name and commit message follow conventions.

**With Claude**:
```
"Validate this branch name: feature/PROJ-123-add-search"
"Is this commit message correct? 'Added new search feature'"
```

**What happens**:
- Validates against naming patterns
- Returns detailed feedback with suggestions if invalid
- Explains what's wrong and how to fix it

**Tool calls**:
```python
# Validate branch
workflow_validate_branch_name("feature/PROJ-123-add-search")
# Returns: Valid feature branch for issue PROJ-123

# Validate commit (this would fail)
workflow_validate_commit_message("Added new search feature")
# Returns: Invalid - missing type prefix, use "feat(search): add search feature"
```

---

### Use Case 4: Generating Correct Names

**Scenario**: You have a description and need to generate a properly formatted branch name or commit message.

**With Claude**:
```
"Generate a branch name for bugfix on issue PROJ-456 about fixing the map crash"
"Generate a commit message for adding OAuth2 login to the auth module"
```

**Tool calls**:
```python
# Generate branch name
workflow_generate_branch_name(
    branch_type="bugfix",
    issue_id="PROJ-456",
    description="Fix map crash on annotation tap"
)
# Returns: bugfix/PROJ-456-fix-map-crash-on-annotation-tap

# Generate commit message
workflow_generate_commit_message(
    commit_type="feat",
    scope="auth",
    subject="Add OAuth2 login flow"
)
# Returns: feat(auth): add oauth2 login flow
```

---

### Use Case 5: Daily Workflow with Claude Code

**Scenario**: You're using Claude Code for your daily development workflow.

**Morning standup**:
```
"Show me my in-progress issues for MYAPP"
```

**Starting work**:
```
"Create a branch for MYAPP-123 about implementing the favorites feature"
```

**During development**:
```
"What's the correct commit message format for a refactor?"
"Validate my commit: refactor(storage): simplify data persistence layer"
```

**Creating PR**:
```
"Create a PR for the current branch linking to MYAPP-123"
```

---

### Use Case 6: Team Onboarding

**Scenario**: A new team member needs to understand the project's conventions.

**With Claude**:
```
"Show me all the naming conventions"
```

**Tool call**:
```python
workflow_get_conventions()
```

**Returns**:
```json
{
  "branch_naming": {
    "format": "<type>/<issue-id>-<description>",
    "types": ["bugfix", "docs", "feature", "hotfix", "release", "spike"],
    "examples": [...]
  },
  "commit_format": {
    "format": "<type>(<scope>): <subject>",
    "types": ["build", "chore", "ci", "docs", "feat", "fix", ...],
    "rules": [...]
  },
  "pr_naming": {...}
}
```

---

## Available Tools

### Linear Tools

| Tool | Description | Key Parameters |
|------|-------------|----------------|
| `linear_list_issues` | List issues from a project | `project`, `state`, `limit` |
| `linear_get_issue` | Get issue details | `issue_id` |
| `linear_create_issue` | Create a new issue | `title`, `project`, `priority`, `labels` |
| `linear_update_issue` | Update an existing issue | `issue_id`, `state`, `assignee`, `title` |
| `linear_list_states` | List workflow states | `project` |
| `linear_list_labels` | List available labels | `project` |

### GitHub Tools

| Tool | Description | Key Parameters |
|------|-------------|----------------|
| `github_list_branches` | List repository branches | `repo`, `limit` |
| `github_create_branch` | Create a new branch | `repo`, `branch_name`, `base_branch` |
| `github_list_prs` | List pull requests | `repo`, `state` |
| `github_create_pr` | Create a pull request | `repo`, `title`, `head`, `base`, `body` |
| `github_get_pr` | Get PR details | `pr_number`, `repo` |
| `github_get_default_branch` | Get default branch | `repo` |

### Workflow Tools

| Tool | Description | Key Parameters |
|------|-------------|----------------|
| `workflow_start_feature` | Create issue + branch | `title`, `project`, `repo`, `branch_type` |
| `workflow_validate_branch_name` | Validate branch name | `branch_name` |
| `workflow_validate_commit_message` | Validate commit message | `message` |
| `workflow_generate_branch_name` | Generate branch name | `branch_type`, `description`, `issue_id` |
| `workflow_generate_commit_message` | Generate commit message | `commit_type`, `subject`, `scope` |
| `workflow_get_conventions` | Get naming reference | - |

---

## Naming Conventions

### Branch Naming

**Format**: `<type>/<issue-id>-<description>`

| Type | Purpose | Example |
|------|---------|---------|
| `feature` | New functionality | `feature/PROJ-123-user-auth` |
| `bugfix` | Bug fixes | `bugfix/PROJ-456-login-crash` |
| `hotfix` | Urgent production fixes | `hotfix/PROJ-789-security-patch` |
| `docs` | Documentation only | `docs/update-readme` |
| `spike` | Research/exploration | `spike/evaluate-framework` |
| `release` | Release preparation | `release/1.2.0` |

### Commit Messages

**Format**: `<type>(<scope>): <subject>` (follows [Conventional Commits](https://www.conventionalcommits.org/))

| Type | Purpose | Example |
|------|---------|---------|
| `feat` | New feature | `feat(auth): add OAuth2 login` |
| `fix` | Bug fix | `fix(map): resolve annotation crash` |
| `docs` | Documentation | `docs(readme): update setup guide` |
| `style` | Formatting | `style: apply formatting rules` |
| `refactor` | Code refactoring | `refactor(storage): simplify persistence` |
| `perf` | Performance | `perf(search): optimize query caching` |
| `test` | Tests | `test(auth): add login unit tests` |
| `chore` | Maintenance | `chore: update dependencies` |
| `build` | Build system | `build: configure CI pipeline` |
| `ci` | CI changes | `ci: add test coverage step` |
| `revert` | Revert changes | `revert: undo auth changes` |

### PR Titles

**Format**: `<Type>/<Issue-ID>: <Title>`

**Examples**:
- `Feature/PROJ-123: User Authentication`
- `Bugfix/PROJ-456: Login Crash Fix`
- `Hotfix/PROJ-789: Critical Security Patch`

---

## Project Structure

```
ARCLinearGitHub-MCP/
├── src/arc_linear_github_mcp/
│   ├── server.py              # FastMCP server entry point
│   ├── config/
│   │   ├── settings.py        # Pydantic settings (env vars)
│   │   └── standards.py       # Naming convention constants
│   ├── clients/
│   │   ├── linear.py          # Linear GraphQL client
│   │   └── github.py          # GitHub REST client
│   ├── tools/
│   │   ├── linear.py          # Linear MCP tools
│   │   ├── github.py          # GitHub MCP tools
│   │   └── workflow.py        # Combined workflow tools
│   ├── validators/
│   │   ├── branch.py          # Branch name validation
│   │   └── commit.py          # Commit message validation
│   └── models/
│       ├── linear.py          # Linear Pydantic models
│       └── github.py          # GitHub Pydantic models
├── tests/
│   └── test_validators/       # Validator unit tests
├── CLAUDE.md                  # AI agent context
├── .env.example               # Environment template
└── pyproject.toml             # Project configuration
```

---

## Testing

```bash
# Run all tests
uv run pytest

# With verbose output
uv run pytest -v

# With coverage report
uv run pytest --cov=arc_linear_github_mcp
```

---

## Development

### Running in Development Mode

```bash
# With MCP Inspector (recommended for debugging)
uv run mcp dev src/arc_linear_github_mcp/server.py

# Direct execution
uv run python -m arc_linear_github_mcp.server
```

### Linting and Formatting

```bash
# Check for issues
uv run ruff check .

# Auto-format code
uv run ruff format .
```

---

## Contributing

1. Create a feature branch following naming conventions
2. Make changes with proper commit messages
3. Ensure all tests pass
4. Create a PR with a descriptive title

---

## License

MIT License - see [LICENSE](LICENSE) for details.
