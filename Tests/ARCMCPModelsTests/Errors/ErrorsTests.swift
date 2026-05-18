//
//  ErrorsTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPModels

// MARK: - ErrorsTests

@Suite(.tags(.unit))
struct ErrorsTests {
    @Test("MCPDomainError — renders human-readable messages") func domainErrorMessages() {
        #expect(MCPDomainError.missingConfiguration("LINEAR_API_KEY").message
            == "Missing configuration: LINEAR_API_KEY")
        #expect(MCPDomainError.workspaceNotFound("arclabs").message
            == "Workspace 'arclabs' is not configured")
        #expect(MCPDomainError.teamNotFound("PLAT").message
            == "Team 'PLAT' was not found in any configured workspace")
        #expect(MCPDomainError.issueNotFound("PLAT-7").message
            == "Issue 'PLAT-7' was not found")
        #expect(MCPDomainError.branchNotFound("feature/x").message
            == "Branch 'feature/x' was not found")
        #expect(MCPDomainError.pullRequestNotFound(42).message
            == "Pull request #42 was not found")
        #expect(MCPDomainError.invalidInput("priority").message
            == "Invalid input: priority")
        #expect(MCPDomainError.workflowConflict("rollback").message
            == "Workflow could not complete: rollback")
        #expect(MCPDomainError.upstream("timeout").message
            == "Upstream error: timeout")
    }

    @Test("MCPDomainError — Equatable holds for same case + payload") func domainErrorEquatable() {
        #expect(MCPDomainError.invalidInput("x") == .invalidInput("x"))
        #expect(MCPDomainError.invalidInput("x") != .invalidInput("y"))
        #expect(MCPDomainError.teamNotFound("PLAT") != .workspaceNotFound("PLAT"))
    }

    @Test("LinearError — preserves status code, message and GraphQL errors") func linearErrorFields() {
        let sut = LinearError(statusCode: 500, message: "boom", graphQLErrors: ["FORBIDDEN"])
        #expect(sut.statusCode == 500)
        #expect(sut.message == "boom")
        #expect(sut.graphQLErrors == ["FORBIDDEN"])
    }

    @Test("LinearError — defaults: nil status, empty errors") func linearErrorDefaults() {
        let sut = LinearError(message: "boom")
        #expect(sut.statusCode == nil)
        #expect(sut.graphQLErrors.isEmpty)
    }

    @Test("GitHubError — preserves status code, message and docs URL") func gitHubErrorFields() {
        let sut = GitHubError(statusCode: 403, message: "Forbidden", documentationURL: "https://docs")
        #expect(sut.statusCode == 403)
        #expect(sut.message == "Forbidden")
        #expect(sut.documentationURL == "https://docs")
    }
}
