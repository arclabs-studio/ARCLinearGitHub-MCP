# ``ARCMCPCore``

Orchestration layer for the ARC Linear + GitHub MCP server.

## Overview

`ARCMCPCore` wires together the foundation modules (`ARCMCPModels`,
`ARCMCPNetworking`, `ARCMCPValidators`) and the data layers
(`ARCMCPLinear`, `ARCMCPGitHub`) into a single dependency-injection
container — `AppDependencies` — and exposes the MCP server interface
through `ToolRegistry`.

The architecture follows Clean Architecture × the microapps SPM
pattern × Majid Jabrayilov's closure-based dependency injection: every
capability needed by a Model Context Protocol tool is a single
`@Sendable async` closure on `AppDependencies`. Production wiring
lives in ``AppDependencies/production(settings:http:)``; tests get a
matching `.mock` factory from the `ARCMCPMocks` target.

`ToolRegistry` registers the 19 MCP tools that the legacy Python
implementation exposed, with byte-compatible request and response
shapes so existing Claude Code configurations only need a binary-path
swap.

## Topics

### Configuration

- ``Settings``

### Dependency Injection

- ``AppDependencies``

### Use Cases

- ``BranchNameComposer``
- ``StartFeatureUseCase``
- ``StartFeatureOutcome``

### MCP Surface

- ``ToolRegistry``
- ``ResponseEnvelope``
