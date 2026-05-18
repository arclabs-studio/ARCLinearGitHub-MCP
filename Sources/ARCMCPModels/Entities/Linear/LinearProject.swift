//
//  LinearProject.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - LinearProject

/// Project that groups a set of Linear issues.
public struct LinearProject: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let key: String?
    public let description: String?

    public init(id: String, name: String, key: String? = nil, description: String? = nil) {
        self.id = id
        self.name = name
        self.key = key
        self.description = description
    }
}
