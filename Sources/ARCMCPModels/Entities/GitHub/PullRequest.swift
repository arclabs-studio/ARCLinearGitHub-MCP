//
//  PullRequest.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - PullRequest

/// GitHub pull request entity.
public struct PullRequest: Codable, Sendable, Hashable {
    public let id: Int
    public let number: Int
    public let title: String
    public let body: String?
    public let state: String
    public let htmlURL: String
    public let head: BranchRef
    public let base: BranchRef
    public let user: GitHubUser?
    public let isDraft: Bool
    public let isMerged: Bool
    public let mergeable: Bool?
    public let createdAt: Date?
    public let updatedAt: Date?
    public let mergedAt: Date?

    public init(id: Int,
                number: Int,
                title: String,
                body: String? = nil,
                state: String,
                htmlURL: String,
                head: BranchRef,
                base: BranchRef,
                user: GitHubUser? = nil,
                isDraft: Bool = false,
                isMerged: Bool = false,
                mergeable: Bool? = nil,
                createdAt: Date? = nil,
                updatedAt: Date? = nil,
                mergedAt: Date? = nil) {
        self.id = id
        self.number = number
        self.title = title
        self.body = body
        self.state = state
        self.htmlURL = htmlURL
        self.head = head
        self.base = base
        self.user = user
        self.isDraft = isDraft
        self.isMerged = isMerged
        self.mergeable = mergeable
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.mergedAt = mergedAt
    }
}
