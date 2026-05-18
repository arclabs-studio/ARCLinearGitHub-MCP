//
//  GitHubError.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GitHubError

/// Error raised by the GitHub data layer. Mirrors Python's `GitHubClientError`.
public struct GitHubError: Error, Sendable, Equatable {
    public let statusCode: Int?
    public let message: String
    public let documentationURL: String?

    public init(statusCode: Int? = nil, message: String, documentationURL: String? = nil) {
        self.statusCode = statusCode
        self.message = message
        self.documentationURL = documentationURL
    }
}
