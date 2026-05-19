//
//  CreateIssueRequest.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation

// MARK: - CreateIssueRequest

/// Input passed to the `IssueCreate` mutation. Mirrors the Pydantic `CreateIssueRequest`.
public struct CreateIssueRequest: Sendable, Hashable {
    public let title: String
    public let teamID: String
    public let description: String?
    public let projectID: String?
    public let priority: Priority
    public let labelIDs: [String]
    public let assigneeID: String?
    public let stateID: String?

    public init(title: String,
                teamID: String,
                description: String? = nil,
                projectID: String? = nil,
                priority: Priority = .normal,
                labelIDs: [String] = [],
                assigneeID: String? = nil,
                stateID: String? = nil) {
        self.title = title
        self.teamID = teamID
        self.description = description
        self.projectID = projectID
        self.priority = priority
        self.labelIDs = labelIDs
        self.assigneeID = assigneeID
        self.stateID = stateID
    }
}
