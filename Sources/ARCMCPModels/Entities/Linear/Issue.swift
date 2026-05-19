//
//  Issue.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Issue

/// Linear issue surfaced by the MCP server.
public struct Issue: Codable, Sendable, Hashable {
    public let id: String
    public let identifier: String
    public let title: String
    public let description: String?
    public let priority: Priority
    public let priorityLabel: String?
    public let state: IssueState?
    public let assignee: LinearUser?
    public let creator: LinearUser?
    public let labels: [Label]
    public let project: LinearProject?
    public let team: Team?
    public let url: String?
    public let createdAt: Date?
    public let updatedAt: Date?

    public init(id: String,
                identifier: String,
                title: String,
                description: String? = nil,
                priority: Priority = .normal,
                priorityLabel: String? = nil,
                state: IssueState? = nil,
                assignee: LinearUser? = nil,
                creator: LinearUser? = nil,
                labels: [Label] = [],
                project: LinearProject? = nil,
                team: Team? = nil,
                url: String? = nil,
                createdAt: Date? = nil,
                updatedAt: Date? = nil) {
        self.id = id
        self.identifier = identifier
        self.title = title
        self.description = description
        self.priority = priority
        self.priorityLabel = priorityLabel
        self.state = state
        self.assignee = assignee
        self.creator = creator
        self.labels = labels
        self.project = project
        self.team = team
        self.url = url
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
