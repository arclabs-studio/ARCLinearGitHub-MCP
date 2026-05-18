//
//  CommitValidationResult.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - CommitValidationResult

/// Outcome of validating a commit subject.
public struct CommitValidationResult: Sendable, Hashable {
    public let isValid: Bool
    public let commitType: CommitType?
    public let scope: String?
    public let subject: String?
    public let error: String?
    public let suggestions: [String]

    public init(isValid: Bool,
                commitType: CommitType? = nil,
                scope: String? = nil,
                subject: String? = nil,
                error: String? = nil,
                suggestions: [String] = []) {
        self.isValid = isValid
        self.commitType = commitType
        self.scope = scope
        self.subject = subject
        self.error = error
        self.suggestions = suggestions
    }
}
