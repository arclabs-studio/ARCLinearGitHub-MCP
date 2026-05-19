//
//  Repository.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Repository

/// GitHub repository metadata.
public struct Repository: Codable, Sendable, Hashable {
    public let id: Int
    public let name: String
    public let fullName: String
    public let description: String?
    public let htmlURL: String
    public let defaultBranch: String
    public let isPrivate: Bool

    public init(id: Int,
                name: String,
                fullName: String,
                description: String? = nil,
                htmlURL: String,
                defaultBranch: String,
                isPrivate: Bool = false) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.description = description
        self.htmlURL = htmlURL
        self.defaultBranch = defaultBranch
        self.isPrivate = isPrivate
    }
}
