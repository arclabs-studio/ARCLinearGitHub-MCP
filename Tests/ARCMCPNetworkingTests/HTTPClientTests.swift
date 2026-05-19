//
//  HTTPClientTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import Foundation
import os
import Testing
@testable import ARCMCPNetworking

// MARK: - HTTPClientTests

@Suite(.tags(.unit, .critical), .serialized) struct HTTPClientTests {
    // MARK: Fixtures

    // swiftlint:disable:next force_unwrapping
    private static let endpoint: URL = .init(string: "https://api.example.com/v1")!

    init() {
        StubURLProtocol.reset()
    }

    // MARK: Happy path

    @Test("returns body on first 2xx response") func returnsBodyOnSuccess() async throws {
        StubURLProtocol.register { _ in
            .success((Self.httpResponse(status: 200), Data("hello".utf8)))
        }
        let sut = makeSUT()
        let response = try await sut.send(HTTPRequest(method: .get, url: Self.endpoint))
        #expect(response.statusCode == 200)
        #expect(response.body == Data("hello".utf8))
        #expect(response.isSuccess)
    }

    // MARK: Retry on 5xx

    @Test("retries on 5xx and returns success once upstream recovers") func retriesOn5xxThenSucceeds() async throws {
        let attemptCounter = OSAllocatedUnfairLock<Int>(initialState: 0)
        StubURLProtocol.register { _ in
            let next = attemptCounter.withLock { value -> Int in
                value += 1
                return value
            }
            if next < 3 {
                return .success((Self.httpResponse(status: 500), Data("err".utf8)))
            }
            return .success((Self.httpResponse(status: 200), Data("ok".utf8)))
        }
        let sleepCalls = OSAllocatedUnfairLock<Int>(initialState: 0)
        let sut = makeSUT(sleeper: { _ in sleepCalls.withLock { $0 += 1 } })
        let response = try await sut.send(HTTPRequest(method: .get, url: Self.endpoint))
        #expect(response.statusCode == 200)
        #expect(attemptCounter.withLock { $0 } == 3)
        #expect(sleepCalls.withLock { $0 } == 2)
    }

    // MARK: Retry exhaustion

    @Test("throws retriesExhausted when every attempt fails with 5xx") func retriesExhaustedAfterMaxAttempts() async {
        let attemptCounter = OSAllocatedUnfairLock<Int>(initialState: 0)
        StubURLProtocol.register { _ in
            attemptCounter.withLock { $0 += 1 }
            return .success((Self.httpResponse(status: 503), Data()))
        }
        let sut = makeSUT(sleeper: { _ in })
        await #expect(throws: HTTPError.self) {
            try await sut.send(HTTPRequest(method: .get, url: Self.endpoint))
        }
        #expect(attemptCounter.withLock { $0 } == 3)
    }

    // MARK: No retry on permanent failure

    @Test("does NOT retry on non-retryable HTTP status (404)") func doesNotRetryOn404() async {
        let attemptCounter = OSAllocatedUnfairLock<Int>(initialState: 0)
        StubURLProtocol.register { _ in
            attemptCounter.withLock { $0 += 1 }
            return .success((Self.httpResponse(status: 404), Data("missing".utf8)))
        }
        let sut = makeSUT(sleeper: { _ in })
        await #expect(throws: HTTPError.self) {
            try await sut.send(HTTPRequest(method: .get, url: Self.endpoint))
        }
        #expect(attemptCounter.withLock { $0 } == 1)
    }

    // MARK: Transport error path

    @Test("URLError surfaces as HTTPError.transport after retries exhausted") func transportErrorBubbles() async {
        StubURLProtocol.register { _ in .failure(URLError(.notConnectedToInternet)) }
        let sut = makeSUT(sleeper: { _ in })
        do {
            _ = try await sut.send(HTTPRequest(method: .get, url: Self.endpoint))
            Issue.record("expected error")
        } catch let error as HTTPError {
            switch error {
            case let .retriesExhausted(inner):
                if case .transport = inner { /* ok */ } else { Issue.record("wrong inner: \(inner)") }
            case .transport:
                break
            default:
                Issue.record("unexpected: \(error)")
            }
        } catch {
            Issue.record("unexpected error: \(error)")
        }
    }
}

// MARK: - Helpers

private extension HTTPClientTests {
    func makeSUT(retryPolicy: RetryPolicy = .default,
                 sleeper: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> HTTPClient {
        HTTPClient(session: StubURLSession.make(),
                   retryPolicy: retryPolicy,
                   timeout: 5,
                   sleeper: sleeper)
    }

    static func httpResponse(status: Int) -> HTTPURLResponse {
        guard let response = HTTPURLResponse(url: endpoint,
                                             statusCode: status,
                                             httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            preconditionFailure("HTTPURLResponse init returned nil for status \(status)")
        }
        return response
    }
}
