//
//  Label.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Label

/// Label attached to a Linear issue.
public struct Label: Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let color: String?

    public init(id: String, name: String, color: String? = nil) {
        self.id = id
        self.name = name
        self.color = color
    }
}
