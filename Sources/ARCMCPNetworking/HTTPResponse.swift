//
//  HTTPResponse.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - HTTPResponse

/// Response returned by `HTTPClient.send(_:)`.
public struct HTTPResponse: Sendable, Hashable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(statusCode: Int, headers: [String: String], body: Data) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }

    /// `true` when the status code falls in the `2xx` success range.
    public var isSuccess: Bool {
        (200 ..< 300).contains(statusCode)
    }
}
