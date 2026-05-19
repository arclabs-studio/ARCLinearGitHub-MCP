//
//  BranchNameComposer.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPValidators
import Foundation

// MARK: - BranchNameComposer

/// Domain-layer helper that composes a branch name from raw user inputs. Wraps
/// `BranchValidator.generate` and maps validation errors into `MCPDomainError`.
public enum BranchNameComposer {
    public static func compose(type: String,
                               description: String,
                               issueID: String?) throws -> String {
        guard let branchType = BranchType(rawValue: type) else {
            let valid = BranchType.allCases.map(\.rawValue).sorted().joined(separator: ", ")
            throw MCPDomainError.invalidInput("Invalid branch type '\(type)'. Valid types: \(valid)")
        }
        do {
            return try BranchValidator.generate(type: branchType,
                                                description: description,
                                                issueID: issueID)
        } catch let error as BranchValidatorError {
            throw MCPDomainError.invalidInput(message(for: error))
        }
    }

    private static func message(for error: BranchValidatorError) -> String {
        switch error {
        case .emptyDescription: "Description cannot be empty"
        case .invalidDescription: "Description must contain at least one valid character"
        case let .invalidIssueID(value): "Invalid issue ID format '\(value)'. Expected format: PROJECT-123"
        }
    }
}
