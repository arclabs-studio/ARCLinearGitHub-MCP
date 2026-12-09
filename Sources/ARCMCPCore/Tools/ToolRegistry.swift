//
//  ToolRegistry.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - ToolRegistry

/// Registers every MCP tool exposed by `arc-mcp` on a `Server` instance.
public enum ToolRegistry {
    /// All 21 tool descriptors, suitable for `ListTools` responses or static inspection.
    public static var allTools: [Tool] {
        LinearToolDefinitions.all + GitHubToolDefinitions.all + WorkflowToolDefinitions.all
    }

    /// Register `ListTools` + `CallTool` method handlers on `server`, dispatching every
    /// MCP tool through `AppDependencies`.
    public static func register(on server: Server, dependencies: AppDependencies) async {
        let tools = allTools
        await server.withMethodHandler(ListTools.self) { _ in
            ListTools.Result(tools: tools)
        }
        await server.withMethodHandler(CallTool.self) { params in
            await dispatch(name: params.name, arguments: params.arguments, dependencies: dependencies)
        }
    }

    /// Dispatch a `tools/call` payload through the matching handler family. Returns an
    /// "unknown tool" envelope when no family claims the name.
    public static func dispatch(name: String,
                                arguments: [String: Value]?,
                                dependencies: AppDependencies) async -> CallTool.Result {
        if let result = await LinearToolHandlers.handle(name: name, arguments: arguments,
                                                        dependencies: dependencies) { return result }
        if let result = await GitHubToolHandlers.handle(name: name, arguments: arguments,
                                                        dependencies: dependencies) { return result }
        if let result = await WorkflowToolHandlers.handle(name: name, arguments: arguments,
                                                          dependencies: dependencies) { return result }
        return ResponseEnvelope.errorResult("Unknown tool '\(name)'")
    }
}
