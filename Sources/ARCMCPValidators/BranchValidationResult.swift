//
//  BranchValidationResult.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - BranchValidationResult

/// Outcome of validating a branch name.
public struct BranchValidationResult: Sendable, Hashable {
    public let isValid: Bool
    public let branchType: BranchType?
    public let issueID: String?
    public let description: String?
    public let error: String?
    public let suggestions: [String]

    public init(isValid: Bool,
                branchType: BranchType? = nil,
                issueID: String? = nil,
                description: String? = nil,
                error: String? = nil,
                suggestions: [String] = []) {
        self.isValid = isValid
        self.branchType = branchType
        self.issueID = issueID
        self.description = description
        self.error = error
        self.suggestions = suggestions
    }
}
