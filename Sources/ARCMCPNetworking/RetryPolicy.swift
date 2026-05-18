//
//  RetryPolicy.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - RetryPolicy

/// Exponential-backoff retry configuration.
///
/// Defaults mirror the Python `tenacity` configuration used by the legacy MCP server:
/// up to **3 attempts** total, waits of **0.5 s, 1 s, 2 s** capped at `maxDelay`, retrying on
/// transport errors, HTTP 429 and HTTP 5xx.
public struct RetryPolicy: Sendable, Hashable {
    public let maxAttempts: Int
    public let baseDelay: Duration
    public let maxDelay: Duration
    public let multiplier: Double

    public init(maxAttempts: Int,
                baseDelay: Duration,
                maxDelay: Duration,
                multiplier: Double) {
        self.maxAttempts = maxAttempts
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.multiplier = multiplier
    }

    /// Default policy — 3 attempts, exponential backoff capped at 2 seconds.
    public static let `default` = RetryPolicy(maxAttempts: 3,
                                              baseDelay: .milliseconds(500),
                                              maxDelay: .seconds(2),
                                              multiplier: 2.0)

    /// No-retry policy used by tests and one-shot callers.
    public static let none = RetryPolicy(maxAttempts: 1,
                                         baseDelay: .zero,
                                         maxDelay: .zero,
                                         multiplier: 1.0)

    /// Delay before the retry that *follows* `attempt` (1-indexed).
    ///
    /// `attempt == 1` returns `baseDelay`; subsequent attempts grow by `multiplier`,
    /// clamped at `maxDelay`.
    public func delay(beforeRetryAfterAttempt attempt: Int) -> Duration {
        guard attempt >= 1 else { return baseDelay }
        let exponent = Double(attempt - 1)
        let scaledSeconds = baseDelay.seconds * pow(multiplier, exponent)
        let cappedSeconds = min(scaledSeconds, maxDelay.seconds)
        return .seconds(cappedSeconds)
    }
}

// MARK: - Duration bridging

private extension Duration {
    var seconds: Double {
        let comps = components
        return Double(comps.seconds) + Double(comps.attoseconds) / 1e18
    }
}
