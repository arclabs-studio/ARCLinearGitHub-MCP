//
//  UpdateIssueRequest.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation

// MARK: - UpdateIssueRequest

/// Input passed to the `IssueUpdate` mutation. Mirrors the Pydantic `UpdateIssueRequest`.
public struct UpdateIssueRequest: Sendable, Hashable {
    public let title: String?
    public let description: String?
    public let priority: Priority?
    public let stateID: String?
    public let assigneeID: String?
    public let labelIDs: [String]?

    public init(title: String? = nil,
                description: String? = nil,
                priority: Priority? = nil,
                stateID: String? = nil,
                assigneeID: String? = nil,
                labelIDs: [String]? = nil) {
        self.title = title
        self.description = description
        self.priority = priority
        self.stateID = stateID
        self.assigneeID = assigneeID
        self.labelIDs = labelIDs
    }

    /// `true` when no field is provided — callers should short-circuit instead of issuing
    /// a no-op mutation.
    public var isEmpty: Bool {
        title == nil
            && description == nil
            && priority == nil
            && stateID == nil
            && assigneeID == nil
            && labelIDs == nil
    }
}
