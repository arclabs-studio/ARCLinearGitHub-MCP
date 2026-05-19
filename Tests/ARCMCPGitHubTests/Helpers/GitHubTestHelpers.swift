//
//  GitHubTestHelpers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPNetworking
import Foundation
@testable import ARCMCPGitHub

// swiftlint:disable force_unwrapping

// MARK: - Shared test fixtures

enum GitHubTestHelpers {
    static let baseURL: URL = .init(string: "https://api.github.com")!
    static let organisation: String = "arclabs-studio"

    static func makeClient() -> GitHubAPIClient {
        let http = HTTPClient(session: StubURLSession.make(),
                              retryPolicy: .none,
                              timeout: 5,
                              sleeper: { _ in })
        return GitHubAPIClient(token: "ghp_test",
                               organisation: organisation,
                               baseURL: baseURL,
                               http: http)
    }

    static func okResponse(forURL url: URL, json: String) -> Result<(HTTPURLResponse, Data), Error> {
        guard let response = HTTPURLResponse(url: url,
                                             statusCode: 200,
                                             httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            preconditionFailure("Failed to build HTTPURLResponse")
        }
        return .success((response, Data(json.utf8)))
    }

    static func errorResponse(statusCode: Int,
                              url: URL,
                              json: String) -> Result<(HTTPURLResponse, Data), Error> {
        guard let response = HTTPURLResponse(url: url,
                                             statusCode: statusCode,
                                             httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            preconditionFailure("Failed to build HTTPURLResponse")
        }
        return .success((response, Data(json.utf8)))
    }
}

// swiftlint:enable force_unwrapping
