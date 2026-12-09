//
//  ConnectSignallingTransport.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

import Foundation
import Logging
import MCP

// MARK: - ConnectSignallingTransport

/// Test transport that forwards to an `InMemoryTransport` and signals once `connect()` has completed.
///
/// `InMemoryTransport` drops messages delivered before its own `connect()` runs. Tests that start the
/// server inside `MCPService.run()` await ``connected`` before the client talks to it.
actor ConnectSignallingTransport: Transport {
    // MARK: Public Properties

    nonisolated let logger: Logger

    /// Yields once, after the wrapped transport is connected, then finishes.
    nonisolated let connected: AsyncStream<Void>

    // MARK: Private Properties

    private let base: InMemoryTransport
    private let continuation: AsyncStream<Void>.Continuation

    // MARK: Initialization

    init(wrapping base: InMemoryTransport) {
        self.base = base
        logger = base.logger
        (connected, continuation) = AsyncStream.makeStream(of: Void.self)
    }

    // MARK: Public Functions

    /// Suspends until the wrapped transport is connected.
    nonisolated func waitUntilConnected() async {
        for await _ in connected {
            return
        }
    }

    func connect() async throws {
        // Finish even when connect throws so waiters never hang.
        defer { continuation.finish() }
        try await base.connect()
        continuation.yield()
    }

    func disconnect() async {
        await base.disconnect()
    }

    func send(_ data: Data) async throws {
        try await base.send(data)
    }

    func receive() -> AsyncThrowingStream<Data, any Error> {
        let base = base
        let (stream, streamContinuation) = AsyncThrowingStream.makeStream(of: Data.self)
        let task = Task {
            do {
                for try await data in await base.receive() {
                    streamContinuation.yield(data)
                }
                streamContinuation.finish()
            } catch {
                streamContinuation.finish(throwing: error)
            }
        }
        streamContinuation.onTermination = { _ in task.cancel() }
        return stream
    }
}
