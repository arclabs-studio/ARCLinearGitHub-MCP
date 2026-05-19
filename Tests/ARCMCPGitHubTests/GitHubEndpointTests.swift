//
//  GitHubEndpointTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPNetworking
import Foundation
import Testing
@testable import ARCMCPGitHub

// MARK: - GitHubEndpointTests

@Suite(.tags(.unit))
struct GitHubEndpointTests {
    @Test("paths mirror python client routing", arguments: [(GitHubEndpoint.repository, "", HTTPMethod.get),
                                                            (.listBranches(perPage: 50), "/branches", .get),
                                                            (.branch(name: "develop"), "/branches/develop", .get),
                                                            (.createRef, "/git/refs", .post),
                                                            (.deleteRef(branch: "feature/x"),
                                                             "/git/refs/heads/feature/x", .delete),
                                                            (.listPullRequests(state: .open, perPage: 30), "/pulls",
                                                             .get),
                                                            (.pullRequest(number: 42), "/pulls/42", .get),
                                                            (.createPullRequest, "/pulls", .post),
                                                            (.updatePullRequest(number: 42), "/pulls/42", .patch),
                                                            (.listCommits(branch: nil, perPage: 30), "/commits", .get)])
    func pathsAndMethods(_ endpoint: GitHubEndpoint, _ suffix: String, _ method: HTTPMethod) {
        #expect(endpoint.pathSuffix == suffix)
        #expect(endpoint.method == method)
    }

    @Test("listBranches encodes per_page query item") func listBranchesQuery() {
        let items = GitHubEndpoint.listBranches(perPage: 25).queryItems
        #expect(items.contains(URLQueryItem(name: "per_page", value: "25")))
    }

    @Test("listPullRequests encodes state + per_page") func listPRsQuery() {
        let items = GitHubEndpoint.listPullRequests(state: .closed, perPage: 5).queryItems
        #expect(items.contains(URLQueryItem(name: "state", value: "closed")))
        #expect(items.contains(URLQueryItem(name: "per_page", value: "5")))
    }

    @Test("listCommits encodes branch only when provided") func listCommitsQuery() {
        #expect(GitHubEndpoint.listCommits(branch: nil, perPage: 30).queryItems.count == 1)
        let items = GitHubEndpoint.listCommits(branch: "develop", perPage: 30).queryItems
        #expect(items.contains(URLQueryItem(name: "sha", value: "develop")))
    }
}
