//
//  GitHubUser.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GitHubUser

/// Lightweight user reference used by branches, PRs and commits.
public struct GitHubUser: Codable, Sendable, Hashable {
    public let login: String
    public let id: Int
    public let avatarURL: String?
    public let htmlURL: String?

    public init(login: String, id: Int, avatarURL: String? = nil, htmlURL: String? = nil) {
        self.login = login
        self.id = id
        self.avatarURL = avatarURL
        self.htmlURL = htmlURL
    }
}
