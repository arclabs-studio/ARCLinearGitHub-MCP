//
//  LinearWorkspace.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - LinearWorkspace

/// Configured Linear workspace with its discovered teams.
///
/// Powers the `linear_list_workspaces` MCP tool. The workspace name is the user-facing
/// identifier used to disambiguate multi-account setups; the API key is held by the
/// configuration layer, never by the entity itself.
public struct LinearWorkspace: Codable, Sendable, Hashable {
    public let name: String
    public let teams: [Team]
    public let viewer: LinearUser?

    public init(name: String, teams: [Team], viewer: LinearUser? = nil) {
        self.name = name
        self.teams = teams
        self.viewer = viewer
    }
}
