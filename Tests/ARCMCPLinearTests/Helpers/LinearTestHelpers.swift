//
//  LinearTestHelpers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPNetworking
import Foundation
@testable import ARCMCPLinear

// swiftlint:disable force_unwrapping

// MARK: - Shared fixtures

enum LinearTestHelpers {
    static let endpoint: URL = .init(string: "https://api.linear.app/graphql")!

    static func makeClient(retryPolicy: RetryPolicy = .none) -> LinearAPIClient {
        let http = HTTPClient(session: StubURLSession.make(),
                              retryPolicy: retryPolicy,
                              timeout: 5,
                              sleeper: { _ in })
        return LinearAPIClient(apiKey: "lin_api_test", endpoint: endpoint, http: http)
    }

    static func okResponse(json: String) -> Result<(HTTPURLResponse, Data), Error> {
        guard let response = HTTPURLResponse(url: endpoint,
                                             statusCode: 200,
                                             httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            preconditionFailure("Failed to build HTTPURLResponse")
        }
        return .success((response, Data(json.utf8)))
    }
}

// swiftlint:enable force_unwrapping
