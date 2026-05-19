//
//  PullRequestState.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - PullRequestState

/// State filter used when listing pull requests.
public enum PullRequestState: String, Codable, Sendable, CaseIterable, Hashable {
    case open
    case closed
    case all
}
