//
//  LinearError.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - LinearError

/// Error raised by the Linear data layer when the GraphQL API returns an error
/// or the transport fails. Mirrors the data captured by Python's `LinearClientError`.
public struct LinearError: Error, Sendable, Equatable {
    public let statusCode: Int?
    public let message: String
    public let graphQLErrors: [String]

    public init(statusCode: Int? = nil, message: String, graphQLErrors: [String] = []) {
        self.statusCode = statusCode
        self.message = message
        self.graphQLErrors = graphQLErrors
    }
}
