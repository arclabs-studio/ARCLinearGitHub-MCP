//
//  Team.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Team

/// Linear team. The `key` (e.g. `PROJ`) is used as a project identifier across MCP tools.
public struct Team: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let key: String

    public init(id: String, name: String, key: String) {
        self.id = id
        self.name = name
        self.key = key
    }
}
