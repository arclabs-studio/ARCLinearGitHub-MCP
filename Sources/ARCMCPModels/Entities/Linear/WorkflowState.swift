//
//  WorkflowState.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - WorkflowState

/// Workflow state defined on a Linear team (e.g. `Backlog`, `In Progress`, `Done`).
public struct WorkflowState: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let type: String
    public let color: String?
    public let team: Team?

    public init(id: String, name: String, type: String, color: String? = nil, team: Team? = nil) {
        self.id = id
        self.name = name
        self.type = type
        self.color = color
        self.team = team
    }
}
