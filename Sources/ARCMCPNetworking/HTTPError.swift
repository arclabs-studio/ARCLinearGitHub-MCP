//
//  HTTPError.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - HTTPError

/// Error raised by `HTTPClient`. Carries enough context for the retry layer to
/// classify the failure and for upper layers to render meaningful messages.
public indirect enum HTTPError: Error, Sendable {
    case transport(URLError)
    case invalidResponse
    case http(statusCode: Int, body: Data)
    case retriesExhausted(lastError: HTTPError)
}

public extension HTTPError {
    /// Status code when the error came from an HTTP response, otherwise `nil`.
    var statusCode: Int? {
        switch self {
        case let .http(code, _): code
        case let .retriesExhausted(inner): inner.statusCode
        default: nil
        }
    }

    /// Whether the error is worth a retry under the default `RetryPolicy`.
    var isRetryable: Bool {
        switch self {
        case .transport: true
        case let .http(code, _): code == 429 || (500 ..< 600).contains(code)
        case .invalidResponse: false
        case let .retriesExhausted(inner): inner.isRetryable
        }
    }
}

// MARK: - Equatable

extension HTTPError: Equatable {
    public static func == (lhs: HTTPError, rhs: HTTPError) -> Bool {
        switch (lhs, rhs) {
        case let (.transport(lhsError), .transport(rhsError)):
            lhsError.code == rhsError.code
        case (.invalidResponse, .invalidResponse):
            true
        case let (.http(lhsCode, lhsData), .http(rhsCode, rhsData)):
            lhsCode == rhsCode && lhsData == rhsData
        case let (.retriesExhausted(lhsInner), .retriesExhausted(rhsInner)):
            lhsInner == rhsInner
        default:
            false
        }
    }
}
