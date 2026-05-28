//
//  Comment.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 28/05/2026.
//

import Foundation

// MARK: - Comment

/// A comment posted on a Linear issue.
public struct Comment: Codable, Sendable, Hashable {
    public let id: String
    public let body: String
    public let url: String?
    public let createdAt: Date?
    public let updatedAt: Date?
    public let user: LinearUser?

    public init(id: String,
                body: String,
                url: String? = nil,
                createdAt: Date? = nil,
                updatedAt: Date? = nil,
                user: LinearUser? = nil) {
        self.id = id
        self.body = body
        self.url = url
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.user = user
    }
}
