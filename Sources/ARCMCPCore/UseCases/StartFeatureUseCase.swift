//
//  StartFeatureUseCase.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPValidators
import Foundation

// MARK: - StartFeatureOutcome

/// Result of the `workflow_start_feature` orchestration.
public struct StartFeatureOutcome: Sendable, Hashable {
    public let issue: Issue
    public let branchName: String
    public let createdBranch: Branch?
    public let branchAlreadyExisted: Bool

    public init(issue: Issue, branchName: String, createdBranch: Branch?, branchAlreadyExisted: Bool) {
        self.issue = issue
        self.branchName = branchName
        self.createdBranch = createdBranch
        self.branchAlreadyExisted = branchAlreadyExisted
    }
}

// MARK: - StartFeatureUseCase

/// Composite use case that creates a Linear issue then a matching GitHub branch.
///
/// Mirrors `tools/workflow.py:workflow_start_feature` including the
/// "branch already exists" short-circuit. When the GitHub side fails after the
/// issue was created, the issue payload is still surfaced through the thrown
/// `MCPDomainError.workflowConflict` so the tool handler can return it to the
/// caller for manual cleanup — matching Python's "issue was created but branch
/// creation failed" behaviour.
public struct StartFeatureUseCase: Sendable {
    private let deps: AppDependencies

    public init(dependencies: AppDependencies) {
        deps = dependencies
    }

    // swiftlint:disable:next function_parameter_count
    public func callAsFunction(title: String,
                               description: String?,
                               project: String?,
                               repo: String?,
                               priority: Priority,
                               branchType: BranchType) async throws -> StartFeatureOutcome {
        let resolvedProject = project ?? deps.defaultProject
        let issue = try await deps.createIssue(resolvedProject, title, description, priority, [])
        let branchName = try BranchValidator.generate(type: branchType,
                                                      description: title,
                                                      issueID: issue.identifier)
        return try await createBranch(name: branchName, repo: repo, issue: issue)
    }
}

// MARK: - Branch creation

private extension StartFeatureUseCase {
    func createBranch(name: String,
                      repo: String?,
                      issue: Issue) async throws -> StartFeatureOutcome {
        if let existing = try await deps.getBranch(repo, name) {
            return StartFeatureOutcome(issue: issue,
                                       branchName: name,
                                       createdBranch: existing,
                                       branchAlreadyExisted: true)
        }
        do {
            let branch = try await deps.createBranch(BranchType.feature.rawValue, name, issue.identifier, repo, nil)
            return StartFeatureOutcome(issue: issue,
                                       branchName: name,
                                       createdBranch: branch,
                                       branchAlreadyExisted: false)
        } catch {
            throw MCPDomainError
                .workflowConflict("Issue \(issue.identifier) created, but branch creation failed: \(error)")
        }
    }
}
