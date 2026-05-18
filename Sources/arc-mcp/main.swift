//
//  main.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPCore
import ARCMCPModels
import Foundation
import Logging
import MCP

// MARK: - Entry point

@main
enum ARCMCPApp {
    static func main() async {
        do {
            try await run()
        } catch let error as MCPDomainError {
            log(.critical, "Configuration error: \(error.message)")
            exit(2)
        } catch {
            log(.critical, "Unhandled error: \(error)")
            exit(1)
        }
    }

    private static func run() async throws {
        let settings = try Settings.fromEnvironment()
        let dependencies = AppDependencies.production(settings: settings)
        let logger = Logger(label: "arc-mcp")
        let server = Server(name: "ARCLinearGitHub-MCP",
                            version: "2.0.0",
                            instructions: "Linear + GitHub workflow tools for ARC Labs Studio.",
                            capabilities: .init(tools: .init(listChanged: false)))
        await ToolRegistry.register(on: server, dependencies: dependencies)
        let transport = StdioTransport(logger: logger)
        try await server.start(transport: transport)
        await server.waitUntilCompleted()
    }

    private static func log(_ level: Logger.Level, _ message: String) {
        var logger = Logger(label: "arc-mcp")
        logger.logLevel = .debug
        logger.log(level: level, "\(message)")
    }
}
