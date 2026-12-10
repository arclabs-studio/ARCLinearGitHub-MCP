//
//  ServerFactory.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

import MCP

// MARK: - ServerFactory

/// Builds the fully wired MCP `Server` used by `arc-mcp`.
public enum ServerFactory {
    /// Create a `Server` with the ``ServerInfo`` identity and every tool from ``ToolRegistry`` registered.
    ///
    /// - Parameter dependencies: Capabilities the tool handlers dispatch through.
    /// - Returns: A server ready to be started on a transport.
    public static func makeServer(dependencies: AppDependencies) async -> Server {
        let server = Server(name: ServerInfo.name,
                            version: ServerInfo.version,
                            instructions: ServerInfo.instructions,
                            capabilities: .init(tools: .init(listChanged: false)))
        await ToolRegistry.register(on: server, dependencies: dependencies)
        return server
    }
}
