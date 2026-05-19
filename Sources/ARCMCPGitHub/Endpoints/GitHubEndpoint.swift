//
//  GitHubEndpoint.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - GitHubEndpoint

/// Type-safe description of every REST path the MCP server hits.
///
/// Mirrors the endpoints used by `clients/github.py`. The associated values are the
/// minimum needed to build the path, never the org/base URL itself (that is supplied
/// by the client at request time).
public enum GitHubEndpoint: Sendable, Hashable {
    case repository
    case listBranches(perPage: Int)
    case branch(name: String)
    case createRef
    case deleteRef(branch: String)
    case listPullRequests(state: PullRequestState, perPage: Int)
    case pullRequest(number: Int)
    case createPullRequest
    case updatePullRequest(number: Int)
    case listCommits(branch: String?, perPage: Int)
}

public extension GitHubEndpoint {
    /// HTTP method paired with the endpoint.
    var method: HTTPMethod {
        switch self {
        case .repository, .listBranches, .branch, .listPullRequests,
             .pullRequest, .listCommits:
            .get
        case .createRef, .createPullRequest:
            .post
        case .updatePullRequest:
            .patch
        case .deleteRef:
            .delete
        }
    }

    /// Path segment appended to `/repos/{owner}/{repo}`. Query items live separately.
    var pathSuffix: String {
        switch self {
        case .repository: ""
        case .listBranches: "/branches"
        case let .branch(name): "/branches/\(name)"
        case .createRef: "/git/refs"
        case let .deleteRef(branch): "/git/refs/heads/\(branch)"
        case .listPullRequests: "/pulls"
        case let .pullRequest(number): "/pulls/\(number)"
        case .createPullRequest: "/pulls"
        case let .updatePullRequest(number): "/pulls/\(number)"
        case .listCommits: "/commits"
        }
    }

    /// Query items appended to the URL.
    var queryItems: [URLQueryItem] {
        switch self {
        case let .listBranches(perPage):
            [URLQueryItem(name: "per_page", value: String(perPage))]
        case let .listPullRequests(state, perPage):
            [URLQueryItem(name: "state", value: state.rawValue),
             URLQueryItem(name: "per_page", value: String(perPage))]
        case let .listCommits(branch, perPage):
            commitQueryItems(branch: branch, perPage: perPage)
        default:
            []
        }
    }

    private func commitQueryItems(branch: String?, perPage: Int) -> [URLQueryItem] {
        var items: [URLQueryItem] = [URLQueryItem(name: "per_page", value: String(perPage))]
        if let branch { items.append(URLQueryItem(name: "sha", value: branch)) }
        return items
    }
}
