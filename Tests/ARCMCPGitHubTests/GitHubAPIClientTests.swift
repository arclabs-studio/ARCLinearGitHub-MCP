//
//  GitHubAPIClientTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPModels
import ARCMCPNetworking
import Foundation
import Testing
@testable import ARCMCPGitHub

// swiftlint:disable force_unwrapping

// MARK: - Repository + branches

@Suite(.tags(.unit), .serialized) struct GitHubRepositoryTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("getRepository hits /repos/{org}/{repo} and decodes payload") func getRepository() async throws {
        StubURLProtocol.register { request in
            #expect(request.url?.path == "/repos/arclabs-studio/MyApp")
            return GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.repositoryJSON)
        }
        let repo = try await GitHubTestHelpers.makeClient().getRepository("MyApp")
        #expect(repo.defaultBranch == "develop")
        #expect(repo.fullName == "arclabs-studio/MyApp")
        #expect(repo.isPrivate)
    }

    @Test("getRepository accepts pre-namespaced repo") func getRepositoryFullPath() async throws {
        StubURLProtocol.register { request in
            #expect(request.url?.path == "/repos/other-org/MyApp")
            return GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.repositoryJSON)
        }
        _ = try await GitHubTestHelpers.makeClient().getRepository("other-org/MyApp")
    }

    @Test("listBranches maps protected + commit sha") func listBranches() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.okResponse(forURL: request.url!, json: """
            [
              {"name":"develop","commit":{"sha":"abc"},"protected":true},
              {"name":"feature/x","commit":{"sha":"def"},"protected":false}
            ]
            """)
        }
        let branches = try await GitHubTestHelpers.makeClient().listBranches(repo: "MyApp")
        #expect(branches.count == 2)
        #expect(branches[0].sha == "abc")
        #expect(branches[0].isProtected)
    }

    @Test("getBranch returns nil on 404") func getBranchMissing() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.errorResponse(statusCode: 404,
                                            url: request.url!,
                                            json: #"{"message":"Branch not found"}"#)
        }
        let branch = try await GitHubTestHelpers.makeClient().getBranch(repo: "MyApp", name: "missing")
        #expect(branch == nil)
    }

    @Test("createBranch fetches base SHA then POSTs new ref") func createBranch() async throws {
        let pathCalls = ThreadSafeBox<[String]>(initial: [])
        StubURLProtocol.register { request in
            pathCalls.update { $0.append(request.url!.path) }
            switch request.url!.path {
            case "/repos/arclabs-studio/MyApp/branches/develop":
                return GitHubTestHelpers.okResponse(forURL: request.url!, json: #"""
                {"name":"develop","commit":{"sha":"basesha"},"protected":true}
                """#)
            case "/repos/arclabs-studio/MyApp":
                return GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.repositoryJSON)
            case "/repos/arclabs-studio/MyApp/git/refs":
                return GitHubTestHelpers.okResponse(forURL: request.url!, json: #"""
                {"ref":"refs/heads/feature/x","object":{"sha":"newsha"}}
                """#)
            default:
                return GitHubTestHelpers.errorResponse(statusCode: 404,
                                                       url: request.url!,
                                                       json: #"{"message":"unknown"}"#)
            }
        }
        let branch = try await GitHubTestHelpers.makeClient().createBranch(repo: "MyApp",
                                                                           branchName: "feature/x")
        #expect(branch.name == "feature/x")
        #expect(branch.sha == "newsha")
        #expect(pathCalls.get().contains("/repos/arclabs-studio/MyApp/git/refs"))
    }

    @Test("deleteBranch returns false on 404, true on 204") func deleteBranch() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.errorResponse(statusCode: 404,
                                            url: request.url!,
                                            json: #"{"message":"not found"}"#)
        }
        let missing = try await GitHubTestHelpers.makeClient().deleteBranch(repo: "MyApp",
                                                                            branchName: "gone")
        #expect(missing == false)

        StubURLProtocol.register { request in
            guard let response = HTTPURLResponse(url: request.url!,
                                                 statusCode: 204,
                                                 httpVersion: "HTTP/1.1",
                                                 headerFields: nil)
            else { preconditionFailure("Failed to build HTTPURLResponse") }
            return .success((response, Data()))
        }
        let deleted = try await GitHubTestHelpers.makeClient().deleteBranch(repo: "MyApp",
                                                                            branchName: "feature/x")
        #expect(deleted == true)
    }

    @Test("getDefaultBranch returns the repository default") func defaultBranch() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.repositoryJSON)
        }
        let branch = try await GitHubTestHelpers.makeClient().getDefaultBranch(repo: "MyApp")
        #expect(branch == "develop")
    }

    // MARK: Fixtures

    static let repositoryJSON: String = #"""
    {
      "id": 1, "name": "MyApp", "full_name": "arclabs-studio/MyApp",
      "description": "Test", "html_url": "https://github.com/arclabs-studio/MyApp",
      "default_branch": "develop", "private": true
    }
    """#
}

// MARK: - Pull requests

@Suite(.tags(.unit, .critical), .serialized) struct GitHubPullRequestTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("listPullRequests maps head + base refs and draft flag") func listPRs() async throws {
        StubURLProtocol.register { request in
            #expect(request.url?.path == "/repos/arclabs-studio/MyApp/pulls")
            return GitHubTestHelpers.okResponse(forURL: request.url!, json: "[\(Self.singlePRJSON)]")
        }
        let prs = try await GitHubTestHelpers.makeClient().listPullRequests(repo: "MyApp")
        #expect(prs.count == 1)
        #expect(prs[0].number == 42)
        #expect(prs[0].head.ref == "feature/x")
        #expect(prs[0].base.ref == "develop")
        #expect(prs[0].isDraft == false)
    }

    @Test("getPullRequest returns nil on 404") func getPRMissing() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.errorResponse(statusCode: 404,
                                            url: request.url!,
                                            json: #"{"message":"not found"}"#)
        }
        let pr = try await GitHubTestHelpers.makeClient().getPullRequest(repo: "MyApp", number: 999)
        #expect(pr == nil)
    }

    @Test("createPullRequest resolves default base when omitted") func createPRResolvesBase() async throws {
        let pathCalls = ThreadSafeBox<[String]>(initial: [])
        StubURLProtocol.register { request in
            pathCalls.update { $0.append(request.url!.path) }
            switch request.url!.path {
            case "/repos/arclabs-studio/MyApp":
                return GitHubTestHelpers.okResponse(forURL: request.url!, json: """
                {"id":1,"name":"MyApp","full_name":"arclabs-studio/MyApp","description":null,
                 "html_url":"https://github.com/x/y","default_branch":"develop","private":false}
                """)
            case "/repos/arclabs-studio/MyApp/pulls":
                return GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.singlePRJSON)
            default:
                return GitHubTestHelpers.errorResponse(statusCode: 404,
                                                       url: request.url!,
                                                       json: #"{"message":"unknown"}"#)
            }
        }
        let pr = try await GitHubTestHelpers.makeClient().createPullRequest(repo: "MyApp",
                                                                            title: "Hi",
                                                                            head: "feature/x")
        #expect(pr.number == 42)
        #expect(pathCalls.get().contains("/repos/arclabs-studio/MyApp/pulls"))
    }

    @Test("updatePullRequest patches title") func updatePR() async throws {
        StubURLProtocol.register { request in
            #expect(request.httpMethod == "PATCH")
            return GitHubTestHelpers.okResponse(forURL: request.url!, json: Self.singlePRJSON)
        }
        let pr = try await GitHubTestHelpers.makeClient().updatePullRequest(repo: "MyApp",
                                                                            number: 42,
                                                                            title: "Renamed")
        #expect(pr.number == 42)
    }

    @Test("422 validation surfaces with errors merged into the message") func validationErrorMessage() async {
        StubURLProtocol.register { request in
            GitHubTestHelpers.errorResponse(statusCode: 422,
                                            url: request.url!,
                                            json: #"""
                                            {"message":"Validation failed","errors":[{"message":"base must exist"}]}
                                            """#)
        }
        do {
            _ = try await GitHubTestHelpers.makeClient().listPullRequests(repo: "MyApp")
            Issue.record("expected error")
        } catch let error as GitHubError {
            #expect(error.statusCode == 422)
            #expect(error.message.contains("Validation failed"))
            #expect(error.message.contains("base must exist"))
        } catch {
            Issue.record("unexpected: \(error)")
        }
    }

    // MARK: Fixtures

    static let singlePRJSON: String = """
    {
      "id":1,"number":42,"title":"Swift migration","body":"…","state":"open",
      "html_url":"https://github.com/x/y/pull/42",
      "head":{"ref":"feature/x","sha":"h"},
      "base":{"ref":"develop","sha":"b"},
      "user":{"login":"ada","id":1},
      "draft":false,"merged":false,"mergeable":null,
      "created_at":"2026-05-10T10:00:00Z","updated_at":"2026-05-10T10:30:00Z","merged_at":null
    }
    """
}

// MARK: - Commits

@Suite(.tags(.unit), .serialized) struct GitHubCommitsTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("listCommits maps inner commit.message + html_url") func listCommits() async throws {
        StubURLProtocol.register { request in
            GitHubTestHelpers.okResponse(forURL: request.url!, json: """
            [{
              "sha": "abc",
              "commit": {"message": "feat: thing"},
              "html_url": "https://c"
            }]
            """)
        }
        let commits = try await GitHubTestHelpers.makeClient().listCommits(repo: "MyApp")
        #expect(commits.count == 1)
        #expect(commits[0].sha == "abc")
        #expect(commits[0].message == "feat: thing")
        #expect(commits[0].htmlURL == "https://c")
    }
}

// MARK: - Test helpers

private final class ThreadSafeBox<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(initial: Value) {
        value = initial
    }

    func update(_ block: (inout Value) -> Void) {
        lock.lock(); defer { lock.unlock() }
        block(&value)
    }

    func get() -> Value {
        lock.lock(); defer { lock.unlock() }
        return value
    }
}

// swiftlint:enable force_unwrapping
