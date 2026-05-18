//
//  LinearUser.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - LinearUser

/// User account in a Linear workspace.
public struct LinearUser: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let email: String?
    public let displayName: String?

    public init(id: String, name: String, email: String? = nil, displayName: String? = nil) {
        self.id = id
        self.name = name
        self.email = email
        self.displayName = displayName
    }
}
