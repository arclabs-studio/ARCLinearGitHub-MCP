# Getting Started

Run the `arc-mcp` server locally and integrate it into Claude Code.

## Install

Build the release executable:

```bash
swift build -c release --product arc-mcp
```

The resulting binary lives at `.build/release/arc-mcp`.

## Configure

The server reads every setting from environment variables. The minimum
required set is documented on ``Settings``:

```bash
export GITHUB_TOKEN=ghp_xxx
export GITHUB_ORG=arclabs-studio
export DEFAULT_PROJECT=PLAT
export DEFAULT_REPO=MyApp
export LINEAR_API_KEY=lin_api_xxx        # or LINEAR_WORKSPACES
```

To address multiple Linear workspaces, set `LINEAR_WORKSPACES` to a
JSON object mapping workspace names to API keys:

```bash
export LINEAR_WORKSPACES='{"ios":"lin_api_a","backend":"lin_api_b"}'
```

## Register in Claude Code

Add the binary to `~/.claude/mcp-servers.json`:

```json
{
  "mcpServers": {
    "arc-linear-github": {
      "command": "/absolute/path/to/.build/release/arc-mcp"
    }
  }
}
```

Restart Claude Code. `/mcp` should now list 19 tools under the
`arc-linear-github` server.

## Programmatic Embedding

Embedding the server inside another Swift executable is two lines on
top of the official `swift-sdk`:

```swift
import ARCMCPCore
import MCP

let settings = try Settings.fromEnvironment()
let dependencies = AppDependencies.production(settings: settings)
let server = Server(name: "my-mcp", version: "1.0.0")
await ToolRegistry.register(on: server, dependencies: dependencies)
try await server.start(transport: StdioTransport())
```

## Topics

### Next Steps

- ``Settings``
- ``AppDependencies``
- ``ToolRegistry``
