//
//  RetryPolicyTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPNetworking

// MARK: - RetryPolicyTests

@Suite(.tags(.unit))
struct RetryPolicyTests {
    @Test("default policy mirrors python tenacity (3 attempts, 0.5 → 2 s cap)") func defaultPolicy() {
        let sut = RetryPolicy.default
        #expect(sut.maxAttempts == 3)
        #expect(sut.baseDelay == .milliseconds(500))
        #expect(sut.maxDelay == .seconds(2))
        #expect(sut.multiplier == 2.0)
    }

    @Test("delay grows exponentially and clamps at maxDelay") func delaysProgress() {
        let sut = RetryPolicy.default
        #expect(sut.delay(beforeRetryAfterAttempt: 1) == .milliseconds(500))
        #expect(sut.delay(beforeRetryAfterAttempt: 2) == .seconds(1))
        #expect(sut.delay(beforeRetryAfterAttempt: 3) == .seconds(2))
        #expect(sut.delay(beforeRetryAfterAttempt: 4) == .seconds(2))
    }

    @Test("none policy reports a single attempt") func nonePolicy() {
        #expect(RetryPolicy.none.maxAttempts == 1)
    }

    @Test("attempt 0 or negative collapses to baseDelay") func nonPositiveAttempt() {
        let sut = RetryPolicy.default
        #expect(sut.delay(beforeRetryAfterAttempt: 0) == .milliseconds(500))
        #expect(sut.delay(beforeRetryAfterAttempt: -3) == .milliseconds(500))
    }
}
