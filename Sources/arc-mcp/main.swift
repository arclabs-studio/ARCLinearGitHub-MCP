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
import ServiceLifecycle

// MARK: - Entry point

@main
enum ARCMCPApp {
    static func main() async {
        // Stdout carries JSON-RPC only; every log line goes to stderr.
        LoggingSystem.bootstrap { label in
            var handler = StreamLogHandler.standardError(label: label)
            handler.logLevel = .info
            return handler
        }
        let logger = Logger(label: "arc-mcp")

        do {
            try await run(logger: logger)
        } catch let error as MCPDomainError {
            logger.critical("Configuration error: \(error.message)")
            exit(2)
        } catch {
            logger.critical("Unhandled error: \(error)")
            exit(1)
        }
    }

    private static func run(logger: Logger) async throws {
        let settings = try Settings.fromEnvironment()
        let dependencies = AppDependencies.production(settings: settings)
        let server = await ServerFactory.makeServer(dependencies: dependencies)
        let transport = StdioTransport(logger: logger)
        let mcpService = MCPService(server: server, transport: transport)
        // `run()` returning (stdin EOF) is a normal exit, not a failure: shut the group down gracefully.
        typealias ServiceConfiguration = ServiceGroupConfiguration.ServiceConfiguration
        let serviceConfiguration = ServiceConfiguration(service: mcpService,
                                                        successTerminationBehavior: .gracefullyShutdownGroup)
        let configuration = ServiceGroupConfiguration(services: [serviceConfiguration],
                                                      gracefulShutdownSignals: [.sigterm, .sigint],
                                                      logger: logger)
        let group = ServiceGroup(configuration: configuration)
        try await group.run()
    }
}
