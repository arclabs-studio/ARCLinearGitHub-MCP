//
//  MCPDomainError.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - MCPDomainError

/// Top-level error type surfaced by use cases and propagated to MCP tool responses.
///
/// Each case carries enough context to be rendered into the Python-compatible
/// `{ "success": false, "error": "…" }` envelope expected by Claude Code clients.
public enum MCPDomainError: Error, Sendable, Equatable {
    case missingConfiguration(String)
    case workspaceNotFound(String)
    case teamNotFound(String)
    case issueNotFound(String)
    case branchNotFound(String)
    case pullRequestNotFound(Int)
    case invalidInput(String)
    case workflowConflict(String)
    case upstream(String)
}

public extension MCPDomainError {
    /// Human-readable error message, matching the wording used by the Python tools.
    var message: String {
        switch self {
        case let .missingConfiguration(field):
            "Missing configuration: \(field)"
        case let .workspaceNotFound(name):
            "Workspace '\(name)' is not configured"
        case let .teamNotFound(key):
            "Team '\(key)' was not found in any configured workspace"
        case let .issueNotFound(identifier):
            "Issue '\(identifier)' was not found"
        case let .branchNotFound(name):
            "Branch '\(name)' was not found"
        case let .pullRequestNotFound(number):
            "Pull request #\(number) was not found"
        case let .invalidInput(reason):
            "Invalid input: \(reason)"
        case let .workflowConflict(reason):
            "Workflow could not complete: \(reason)"
        case let .upstream(reason):
            "Upstream error: \(reason)"
        }
    }
}
