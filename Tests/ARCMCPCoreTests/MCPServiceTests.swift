//
//  MCPServiceTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

import ARCMCPMocks
import Foundation
import MCP
import ServiceLifecycle
import ServiceLifecycleTestKit
import Testing
@testable import ARCMCPCore

// MARK: - MCPService lifecycle

@Suite(.tags(.integration))
struct MCPServiceTests {
    // MARK: Helpers

    private enum Outcome: Sendable {
        case returned
        case timedOut
    }

    private struct SUT {
        let service: MCPService
        let server: Server
        let serverTransport: ConnectSignallingTransport
        let client: Client
        let clientTransport: any Transport
    }

    private func makeSUT() async -> SUT {
        let server = await ServerFactory.makeServer(dependencies: .mock())
        let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
        let signallingTransport = ConnectSignallingTransport(wrapping: serverTransport)
        let service = MCPService(server: server, transport: signallingTransport)
        let client = Client(name: "ARCMCPCoreTests", version: "0.0.1")
        return SUT(service: service,
                   server: server,
                   serverTransport: signallingTransport,
                   client: client, clientTransport: clientTransport)
    }

    /// Runs `service` while `driver` interacts with it, and reports whether `run()` returned before `timeout`.
    private func runService(_ sut: SUT,
                            timeout: Duration = .seconds(5),
                            driver: @Sendable () async throws -> Void) async throws -> Outcome {
        try await withThrowingTaskGroup(of: Outcome.self) { group in
            let service = sut.service
            group.addTask {
                try await service.run()
                return .returned
            }
            group.addTask {
                try await Task.sleep(for: timeout)
                return .timedOut
            }
            // InMemoryTransport drops messages sent before the server side connects.
            await sut.serverTransport.waitUntilConnected()
            try await driver()
            let first = try await group.next() ?? .timedOut
            if first == .timedOut {
                // Unblock the still-running service so the group can finish.
                await sut.server.stop()
            }
            group.cancelAll()
            return first
        }
    }

    // MARK: Tests

    @Test("graceful shutdown makes run() return") func gracefulShutdown() async throws {
        // Given
        let sut = await makeSUT()

        // When
        let outcome = try await testGracefulShutdown { trigger in
            try await runService(sut) {
                _ = try await sut.client.connect(transport: sut.clientTransport)
                trigger.triggerGracefulShutdown()
            }
        }

        // Then
        if outcome == .timedOut {
            Issue.record("MCPService.run() did not return within the timeout after graceful shutdown")
        }
        #expect(outcome == .returned)
        await sut.client.disconnect()
    }

    @Test("peer disconnection (EOF) makes run() return without a shutdown signal") func peerDisconnect() async throws {
        // Given
        let sut = await makeSUT()

        // When
        let outcome = try await runService(sut) {
            _ = try await sut.client.connect(transport: sut.clientTransport)
            await sut.client.disconnect()
        }

        // Then
        if outcome == .timedOut {
            Issue.record("MCPService.run() did not return within the timeout after the client disconnected")
        }
        #expect(outcome == .returned)
    }
}
