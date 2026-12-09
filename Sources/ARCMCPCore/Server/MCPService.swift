//
//  MCPService.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

import MCP
import ServiceLifecycle

// MARK: - MCPService

/// Runs an MCP `Server` on a transport as a `ServiceLifecycle` service.
///
/// `run()` returns when the transport closes (for stdio: stdin reaches EOF) or when the
/// enclosing `ServiceGroup` triggers graceful shutdown (for example on SIGTERM or SIGINT).
public struct MCPService: Service {
    // MARK: Private Properties

    private let server: Server
    private let transport: any Transport

    // MARK: Initialization

    /// Create a service for `server` on `transport`.
    ///
    /// - Parameters:
    ///   - server: The configured MCP server.
    ///   - transport: The transport the server listens on.
    public init(server: Server, transport: any Transport) {
        self.server = server
        self.transport = transport
    }

    // MARK: Public Functions

    /// Start the server and wait until it completes, graceful shutdown is triggered or the task is cancelled.
    ///
    /// The server is always stopped (transport disconnected, pending requests failed) before this returns.
    public func run() async throws {
        let server = server
        try await server.start(transport: transport)
        await withTaskCancellationHandler {
            await withGracefulShutdownHandler {
                await server.waitUntilCompleted()
            } onGracefulShutdown: {
                Task { await server.stop() }
            }
        } onCancel: {
            Task { await server.stop() }
        }
        // `stop()` is idempotent; awaiting it here makes teardown deterministic.
        await server.stop()
    }
}
