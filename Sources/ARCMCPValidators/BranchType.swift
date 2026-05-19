//
//  BranchType.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - BranchType

/// Allowed branch-name prefixes (mirrors `BranchType` in `config/standards.py`).
public enum BranchType: String, Codable, Sendable, CaseIterable, Hashable {
    case feature
    case bugfix
    case hotfix
    case docs
    case spike
    case release

    /// Title-case prefix used in PR titles (e.g. `Feature/PROJ-123: …`).
    public var pullRequestPrefix: String {
        rawValue.prefix(1).uppercased() + rawValue.dropFirst()
    }
}
