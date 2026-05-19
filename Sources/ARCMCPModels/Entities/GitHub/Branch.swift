//
//  Branch.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Branch

/// GitHub branch (high-level — see `BranchRef` for the underlying git ref).
public struct Branch: Codable, Sendable, Hashable {
    public let name: String
    public let sha: String?
    public let isProtected: Bool
    public let commitURL: String?

    public init(name: String, sha: String? = nil, isProtected: Bool = false, commitURL: String? = nil) {
        self.name = name
        self.sha = sha
        self.isProtected = isProtected
        self.commitURL = commitURL
    }
}
