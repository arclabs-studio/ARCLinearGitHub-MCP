//
//  GitHubEntitiesTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPModels

// MARK: - GitHubEntitiesTests

@Suite(.tags(.unit))
struct GitHubEntitiesTests {
    @Test("PullRequestState — raw values") func pullRequestStateRawValues() {
        #expect(PullRequestState.open.rawValue == "open")
        #expect(PullRequestState.closed.rawValue == "closed")
        #expect(PullRequestState.all.rawValue == "all")
    }

    @Test("Repository — round-trip preserves every field") func repositoryRoundTrip() throws {
        let sut = Repository(id: 1,
                             name: "ARCLinearGitHub-MCP",
                             fullName: "arclabs-studio/ARCLinearGitHub-MCP",
                             description: "MCP server",
                             htmlURL: "https://github.com/arclabs-studio/ARCLinearGitHub-MCP",
                             defaultBranch: "develop",
                             isPrivate: true)
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("GitHubUser — round-trip preserves every field") func userRoundTrip() throws {
        let sut = GitHubUser(login: "ada", id: 7, avatarURL: "https://a/img", htmlURL: "https://a")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("Branch — round-trip preserves every field") func branchRoundTrip() throws {
        let sut = Branch(name: "develop", sha: "deadbeef", isProtected: true, commitURL: "https://c")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("BranchRef — round-trip preserves every field") func branchRefRoundTrip() throws {
        let sut = BranchRef(ref: "refs/heads/develop", sha: "abc123", url: "https://u")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("PullRequest — round-trip preserves nested refs and dates") func pullRequestRoundTrip() throws {
        let sut = PullRequest(id: 1,
                              number: 42,
                              title: "Swift migration",
                              body: "Replaces Python MCP server",
                              state: "open",
                              htmlURL: "https://github.com/x/y/pull/42",
                              head: BranchRef(ref: "feature/swift", sha: "h"),
                              base: BranchRef(ref: "develop", sha: "b"),
                              user: GitHubUser(login: "ada", id: 1),
                              isDraft: false,
                              isMerged: false,
                              mergeable: true,
                              createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                              updatedAt: Date(timeIntervalSince1970: 1_700_001_000),
                              mergedAt: nil)
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("GitHubCommit — round-trip preserves every field") func commitRoundTrip() throws {
        let sut = GitHubCommit(sha: "abc",
                               message: "feat: thing",
                               author: GitHubUser(login: "ada", id: 1),
                               htmlURL: "https://c",
                               committedDate: Date(timeIntervalSince1970: 1_700_000_000))
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("GitRef — round-trip preserves every field") func gitRefRoundTrip() throws {
        let sut = GitRef(ref: "refs/heads/x", objectSHA: "sha", url: "https://u")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }
}

// MARK: - Helpers

private extension GitHubEntitiesTests {
    @discardableResult func roundTrip<T: Codable & Equatable>(_ value: T) throws -> T {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}
