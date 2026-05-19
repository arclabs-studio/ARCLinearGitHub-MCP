//
//  GitHubCommit.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GitHubCommit

/// GitHub commit metadata returned by the REST commits endpoints.
public struct GitHubCommit: Codable, Sendable, Hashable {
    public let sha: String
    public let message: String
    public let author: GitHubUser?
    public let htmlURL: String?
    public let committedDate: Date?

    public init(sha: String,
                message: String,
                author: GitHubUser? = nil,
                htmlURL: String? = nil,
                committedDate: Date? = nil) {
        self.sha = sha
        self.message = message
        self.author = author
        self.htmlURL = htmlURL
        self.committedDate = committedDate
    }
}
