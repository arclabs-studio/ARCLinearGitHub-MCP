//
//  HTTPErrorTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPNetworking

// MARK: - HTTPErrorTests

@Suite(.tags(.unit))
struct HTTPErrorTests {
    @Test("status code surfaces from http and retriesExhausted") func statusCodes() {
        #expect(HTTPError.http(statusCode: 404, body: Data()).statusCode == 404)
        #expect(HTTPError.retriesExhausted(lastError: .http(statusCode: 500, body: Data()))
            .statusCode == 500)
        #expect(HTTPError.transport(URLError(.networkConnectionLost)).statusCode == nil)
        #expect(HTTPError.invalidResponse.statusCode == nil)
    }

    @Test("isRetryable matches python tenacity classification") func retryClassification() {
        #expect(HTTPError.transport(URLError(.networkConnectionLost)).isRetryable)
        #expect(HTTPError.http(statusCode: 429, body: Data()).isRetryable)
        #expect(HTTPError.http(statusCode: 500, body: Data()).isRetryable)
        #expect(HTTPError.http(statusCode: 503, body: Data()).isRetryable)
        #expect(!HTTPError.http(statusCode: 400, body: Data()).isRetryable)
        #expect(!HTTPError.http(statusCode: 404, body: Data()).isRetryable)
        #expect(!HTTPError.invalidResponse.isRetryable)
    }

    @Test("equality compares case + payload") func equality() {
        #expect(HTTPError.invalidResponse == .invalidResponse)
        #expect(HTTPError.http(statusCode: 500, body: Data()) == .http(statusCode: 500, body: Data()))
        #expect(HTTPError.http(statusCode: 500, body: Data()) != .http(statusCode: 502, body: Data()))
        #expect(HTTPError.transport(URLError(.timedOut)) == .transport(URLError(.timedOut)))
        #expect(HTTPError.transport(URLError(.timedOut)) != .transport(URLError(.cancelled)))
    }
}
