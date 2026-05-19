//
//  GitHubAPIClient.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - GitHubAPIClient

/// Actor wrapping the GitHub REST API, mirroring `clients/github.py`.
public actor GitHubAPIClient {
    // MARK: Public properties

    // swiftlint:disable:next force_unwrapping
    public static let defaultBaseURL: URL = .init(string: "https://api.github.com")!
    public static let defaultAPIVersion: String = "2022-11-28"

    // MARK: Private properties

    private let baseURL: URL
    private let organisation: String
    private let token: String
    private let apiVersion: String
    private let http: HTTPClient
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    // MARK: Initializer

    public init(token: String,
                organisation: String,
                baseURL: URL = GitHubAPIClient.defaultBaseURL,
                apiVersion: String = GitHubAPIClient.defaultAPIVersion,
                http: HTTPClient = HTTPClient()) {
        self.token = token
        self.organisation = organisation
        self.baseURL = baseURL
        self.apiVersion = apiVersion
        self.http = http
        decoder = GitHubAPIClient.makeDecoder()
        encoder = JSONEncoder()
    }

    // MARK: Public API — repository

    public func getRepository(_ repo: String) async throws -> Repository {
        let dto: RepositoryDTO = try await send(.repository, repo: repo)
        return dto.toEntity()
    }

    public func getDefaultBranch(repo: String) async throws -> String {
        try await getRepository(repo).defaultBranch
    }

    // MARK: Public API — branches

    public func listBranches(repo: String, perPage: Int = 100) async throws -> [Branch] {
        let dtos: [BranchDTO] = try await send(.listBranches(perPage: perPage), repo: repo)
        return dtos.map { $0.toEntity() }
    }

    public func getBranch(repo: String, name: String) async throws -> Branch? {
        do {
            let dto: BranchDTO = try await send(.branch(name: name), repo: repo)
            return dto.toEntity()
        } catch let error as GitHubError where error.statusCode == 404 {
            return nil
        }
    }

    public func createBranch(repo: String,
                             branchName: String,
                             baseBranch: String? = nil) async throws -> Branch {
        let resolvedBase = try await resolveBaseBranchName(repo: repo, override: baseBranch)
        guard let base = try await getBranch(repo: repo, name: resolvedBase) else {
            throw GitHubError(statusCode: 404, message: "Base branch '\(resolvedBase)' not found")
        }
        guard let sha = base.sha else {
            throw GitHubError(message: "Base branch '\(resolvedBase)' has no commit SHA")
        }
        struct CreateRefBody: Encodable, Sendable {
            let ref: String
            let sha: String
        }
        let body = CreateRefBody(ref: "refs/heads/\(branchName)", sha: sha)
        let dto: GitRefDTO = try await send(.createRef, repo: repo, body: body)
        return Branch(name: branchName, sha: dto.object?.sha, isProtected: false)
    }

    @discardableResult public func deleteBranch(repo: String, branchName: String) async throws -> Bool {
        do {
            try await sendVoid(.deleteRef(branch: branchName), repo: repo)
            return true
        } catch let error as GitHubError where error.statusCode == 404 {
            return false
        }
    }

    // MARK: Public API — pull requests

    public func listPullRequests(repo: String,
                                 state: PullRequestState = .open,
                                 perPage: Int = 30) async throws -> [PullRequest] {
        let dtos: [PullRequestDTO] = try await send(.listPullRequests(state: state, perPage: perPage),
                                                    repo: repo)
        return dtos.map { $0.toEntity() }
    }

    public func getPullRequest(repo: String, number: Int) async throws -> PullRequest? {
        do {
            let dto: PullRequestDTO = try await send(.pullRequest(number: number), repo: repo)
            return dto.toEntity()
        } catch let error as GitHubError where error.statusCode == 404 {
            return nil
        }
    }

    public func createPullRequest(repo: String,
                                  title: String,
                                  head: String,
                                  base: String? = nil,
                                  body: String? = nil,
                                  draft: Bool = false) async throws -> PullRequest {
        let resolvedBase = try await resolveBaseBranchName(repo: repo, override: base)
        struct CreatePRBody: Encodable, Sendable {
            let title: String
            let head: String
            let base: String
            let draft: Bool
            let body: String?
        }
        let request = CreatePRBody(title: title, head: head, base: resolvedBase, draft: draft, body: body)
        let dto: PullRequestDTO = try await send(.createPullRequest, repo: repo, body: request)
        return dto.toEntity()
    }

    public func updatePullRequest(repo: String,
                                  number: Int,
                                  title: String? = nil,
                                  body: String? = nil,
                                  state: String? = nil) async throws -> PullRequest {
        struct UpdatePRBody: Encodable, Sendable {
            let title: String?
            let body: String?
            let state: String?
        }
        let request = UpdatePRBody(title: title, body: body, state: state)
        let dto: PullRequestDTO = try await send(.updatePullRequest(number: number), repo: repo, body: request)
        return dto.toEntity()
    }

    // MARK: Public API — commits

    public func listCommits(repo: String,
                            branch: String? = nil,
                            perPage: Int = 30) async throws -> [GitHubCommit] {
        let dtos: [CommitDTO] = try await send(.listCommits(branch: branch, perPage: perPage),
                                               repo: repo)
        return dtos.map { $0.toEntity() }
    }
}

// MARK: - Request plumbing

private extension GitHubAPIClient {
    func send<Payload: Decodable & Sendable>(_ endpoint: GitHubEndpoint,
                                             repo: String,
                                             body: (some Encodable & Sendable)? = EmptyBody?
                                                 .none) async throws -> Payload {
        let response = try await rawSend(endpoint, repo: repo, body: body)
        return try decode(response.body)
    }

    func sendVoid(_ endpoint: GitHubEndpoint,
                  repo: String) async throws {
        _ = try await rawSend(endpoint, repo: repo, body: EmptyBody?.none)
    }

    func rawSend(_ endpoint: GitHubEndpoint,
                 repo: String,
                 body: (some Encodable & Sendable)?) async throws -> HTTPResponse {
        let request = try makeRequest(endpoint, repo: repo, body: body)
        do {
            return try await http.send(request)
        } catch let error as HTTPError {
            throw mapHTTPError(error)
        }
    }

    func makeRequest(_ endpoint: GitHubEndpoint,
                     repo: String,
                     body: (some Encodable & Sendable)?) throws -> HTTPRequest {
        var components = URLComponents(url: baseURL.appendingPathComponent(repoPath(repo) + endpoint.pathSuffix),
                                       resolvingAgainstBaseURL: false)
        if !endpoint.queryItems.isEmpty {
            components?.queryItems = endpoint.queryItems
        }
        guard let url = components?.url else {
            throw GitHubError(message: "Failed to build URL for \(endpoint)")
        }
        let payload = try body.flatMap { try encoder.encode($0) }
        return HTTPRequest(method: endpoint.method, url: url, headers: defaultHeaders, body: payload)
    }

    func repoPath(_ repo: String) -> String {
        if repo.contains("/") { return "/repos/\(repo)" }
        return "/repos/\(organisation)/\(repo)"
    }

    var defaultHeaders: [String: String] {
        ["Authorization": "Bearer \(token)",
         "Accept": "application/vnd.github+json",
         "X-GitHub-Api-Version": apiVersion,
         "Content-Type": "application/json"]
    }

    func resolveBaseBranchName(repo: String, override: String?) async throws -> String {
        if let override { return override }
        return try await getDefaultBranch(repo: repo)
    }

    func decode<Payload: Decodable & Sendable>(_ data: Data) throws -> Payload {
        do {
            return try decoder.decode(Payload.self, from: data)
        } catch {
            throw GitHubError(message: "Failed to decode response: \(error)")
        }
    }

    func mapHTTPError(_ error: HTTPError) -> GitHubError {
        switch error {
        case let .http(statusCode, data):
            let parsed = try? decoder.decode(GitHubErrorDTO.self, from: data)
            let messageBase = parsed?.message ?? "GitHub API error: \(statusCode)"
            let details = (parsed?.errors ?? []).compactMap { $0.message }.joined(separator: ", ")
            let message = details.isEmpty ? messageBase : "\(messageBase): \(details)"
            return GitHubError(statusCode: statusCode,
                               message: message,
                               documentationURL: parsed?.documentationURL)
        case let .transport(urlError):
            return GitHubError(message: "Transport error: \(urlError.localizedDescription)")
        case .invalidResponse:
            return GitHubError(message: "Invalid response from GitHub")
        case let .retriesExhausted(inner):
            return mapHTTPError(inner)
        }
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

private struct EmptyBody: Encodable {}
