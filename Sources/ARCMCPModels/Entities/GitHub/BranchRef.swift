//
//  BranchRef.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - BranchRef

/// Low-level branch reference, mirroring the GitHub PR `head` / `base` payload.
public struct BranchRef: Codable, Sendable, Hashable {
    public let ref: String
    public let sha: String
    public let url: String?

    public init(ref: String, sha: String, url: String? = nil) {
        self.ref = ref
        self.sha = sha
        self.url = url
    }
}
