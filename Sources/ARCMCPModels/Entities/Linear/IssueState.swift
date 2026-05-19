//
//  IssueState.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - IssueState

/// State attached to a Linear issue (subset of `WorkflowState` fields embedded in `Issue`).
public struct IssueState: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let type: String?
    public let color: String?

    public init(id: String, name: String, type: String? = nil, color: String? = nil) {
        self.id = id
        self.name = name
        self.type = type
        self.color = color
    }
}
