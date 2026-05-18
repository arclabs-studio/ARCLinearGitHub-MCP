//
//  CommitType.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - CommitType

/// Allowed commit-message types (Conventional Commits — mirrors Python `CommitType`).
public enum CommitType: String, Codable, Sendable, CaseIterable, Hashable {
    case feat
    case fix
    case docs
    case style
    case refactor
    case perf
    case test
    case chore
    case build
    case ci
    case revert

    /// Human-readable description matching `COMMIT_TYPE_DESCRIPTIONS` in the Python config.
    public var description: String {
        switch self {
        case .feat: "A new feature"
        case .fix: "A bug fix"
        case .docs: "Documentation only changes"
        case .style: "Changes that do not affect the meaning of the code"
        case .refactor: "A code change that neither fixes a bug nor adds a feature"
        case .perf: "A code change that improves performance"
        case .test: "Adding missing tests or correcting existing tests"
        case .chore: "Other changes that don't modify src or test files"
        case .build: "Changes that affect the build system or external dependencies"
        case .ci: "Changes to CI configuration files and scripts"
        case .revert: "Reverts a previous commit"
        }
    }
}
