//
//  HTTPClient.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - HTTPClient

/// Actor wrapping `URLSession` with the studio's standard retry policy.
///
/// Tests inject a custom `URLSession` (built from a `URLSessionConfiguration` with a
/// `URLProtocol` stub) and a no-op clock so retry delays do not slow them down.
public actor HTTPClient {
    // MARK: Public properties

    public let timeout: TimeInterval

    // MARK: Private properties

    private let session: URLSession
    private let retryPolicy: RetryPolicy
    private let sleeper: @Sendable (Duration) async throws -> Void

    // MARK: Initializer

    public init(session: URLSession = .shared,
                retryPolicy: RetryPolicy = .default,
                timeout: TimeInterval = 30,
                sleeper: (@Sendable (Duration) async throws -> Void)? = nil) {
        self.session = session
        self.retryPolicy = retryPolicy
        self.timeout = timeout
        self.sleeper = sleeper ?? { duration in try await Task.sleep(for: duration) }
    }

    // MARK: Public API

    /// Execute `request` with retry. Throws `HTTPError` on permanent failure.
    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        var lastError: HTTPError = .invalidResponse
        for attempt in 1 ... retryPolicy.maxAttempts {
            do {
                return try await execute(request)
            } catch let error as HTTPError where error.isRetryable && attempt < retryPolicy.maxAttempts {
                lastError = error
                try await sleeper(retryPolicy.delay(beforeRetryAfterAttempt: attempt))
                continue
            } catch let error as HTTPError {
                throw error
            }
        }
        throw HTTPError.retriesExhausted(lastError: lastError)
    }
}

// MARK: - Private

private extension HTTPClient {
    func execute(_ request: HTTPRequest) async throws -> HTTPResponse {
        let urlRequest = request.makeURLRequest(timeout: timeout)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let error as URLError {
            throw HTTPError.transport(error)
        }
        guard let http = response as? HTTPURLResponse else {
            throw HTTPError.invalidResponse
        }
        let headers = http.allHeaderFields.reduce(into: [String: String]()) { acc, pair in
            if let key = pair.key as? String, let value = pair.value as? String {
                acc[key] = value
            }
        }
        let result = HTTPResponse(statusCode: http.statusCode, headers: headers, body: data)
        if result.isSuccess { return result }
        throw HTTPError.http(statusCode: http.statusCode, body: data)
    }
}
