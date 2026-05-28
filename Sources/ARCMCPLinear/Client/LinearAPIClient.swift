//
//  LinearAPIClient.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - LinearAPIClient

/// Actor that drives every call against a single Linear workspace's GraphQL endpoint.
public actor LinearAPIClient {
    // MARK: Public properties

    // swiftlint:disable:next force_unwrapping
    public static let defaultEndpoint: URL = .init(string: "https://api.linear.app/graphql")!

    // MARK: Private properties

    private let endpoint: URL
    private let apiKey: String
    private let http: HTTPClient
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    // MARK: Initializer

    public init(apiKey: String,
                endpoint: URL = LinearAPIClient.defaultEndpoint,
                http: HTTPClient = HTTPClient()) {
        self.endpoint = endpoint
        self.apiKey = apiKey
        self.http = http
        decoder = LinearAPIClient.makeDecoder()
        encoder = JSONEncoder()
    }

    // MARK: Public API — viewer + teams + users

    public func getViewer() async throws -> LinearUser {
        try await execute(LinearQueries.viewer, payload: LinearViewerData.self).viewer.toEntity()
    }

    public func listTeams() async throws -> [Team] {
        try await execute(LinearQueries.teams, payload: LinearTeamsData.self)
            .teams.nodes.map { $0.toEntity() }
    }

    public func getTeam(byKey key: String) async throws -> Team? {
        let target = key.uppercased()
        return try await listTeams().first { $0.key.uppercased() == target }
    }

    public func listUsers() async throws -> [LinearUser] {
        try await execute(LinearQueries.users, payload: LinearUsersData.self)
            .users.nodes.map { $0.toEntity() }
    }

    // MARK: Public API — workflow states + labels

    public func listWorkflowStates(teamID: String) async throws -> [WorkflowState] {
        let payload = try await execute(LinearQueries.workflowStates,
                                        variables: ["teamId": .string(teamID)],
                                        payload: LinearWorkflowStatesData.self)
        return payload.workflowStates.nodes.map { $0.toEntity() }
    }

    public func getState(teamID: String, name: String) async throws -> WorkflowState? {
        let target = name.lowercased()
        return try await listWorkflowStates(teamID: teamID).first { $0.name.lowercased() == target }
    }

    public func listLabels(teamID: String) async throws -> [Label] {
        try await execute(LinearQueries.labels,
                          variables: ["teamId": .string(teamID)],
                          payload: LinearLabelsData.self).issueLabels.nodes.map { $0.toEntity() }
    }

    // MARK: Public API — issues read

    public func listIssues(teamKey: String, state: String? = nil, first: Int = 50) async throws -> [Issue] {
        var parts = ["team: { key: { eq: \"\(teamKey)\" } }"]
        if let state {
            parts.append("state: { name: { eq: \"\(state)\" } }")
        }
        let filter = parts.joined(separator: ", ")
        let interpolated = LinearQueries.issues.replacingOccurrences(of: "{{FILTER}}", with: filter)
        let payload = try await execute(interpolated,
                                        variables: ["first": .int(first)],
                                        payload: LinearIssuesData.self)
        return payload.issues.nodes.map { $0.toEntity() }
    }

    public func getIssue(id: String) async throws -> Issue? {
        do {
            let payload = try await execute(LinearQueries.issueByID,
                                            variables: ["id": .string(id)],
                                            payload: LinearIssueByIDData.self)
            return payload.issue?.toEntity()
        } catch is LinearError {
            return nil
        }
    }

    public func searchIssue(identifier: String) async throws -> Issue? {
        guard let dash = identifier.firstIndex(of: "-") else { return nil }
        let teamKey = String(identifier[..<dash])
        let numberString = String(identifier[identifier.index(after: dash)...])
        guard let number = Int(numberString) else { return nil }
        let filter: GraphQLValue = .object(["team": .object(["key": .object(["eq": .string(teamKey.uppercased())])]),
                                            "number": .object(["eq": .int(number)])])
        let payload = try await execute(LinearQueries.issueByIdentifier,
                                        variables: ["filter": filter],
                                        payload: LinearIssuesData.self)
        return payload.issues.nodes.first?.toEntity()
    }

    // MARK: Public API — issues mutate

    public func createIssue(_ request: CreateIssueRequest) async throws -> Issue {
        var input: [String: GraphQLValue] = ["title": .string(request.title),
                                             "teamId": .string(request.teamID),
                                             "priority": .int(request.priority.rawValue)]
        if let description = request.description { input["description"] = .string(description) }
        if let projectID = request.projectID { input["projectId"] = .string(projectID) }
        if let assigneeID = request.assigneeID { input["assigneeId"] = .string(assigneeID) }
        if let stateID = request.stateID { input["stateId"] = .string(stateID) }
        if !request.labelIDs.isEmpty {
            input["labelIds"] = .array(request.labelIDs.map { .string($0) })
        }
        let payload = try await execute(LinearQueries.issueCreate,
                                        variables: ["input": .object(input)],
                                        payload: LinearIssueCreateData.self)
        guard payload.issueCreate.success, let issue = payload.issueCreate.issue else {
            throw LinearError(message: "Failed to create issue")
        }
        return issue.toEntity()
    }

    public func updateIssue(id: String, request: UpdateIssueRequest) async throws -> Issue {
        var input: [String: GraphQLValue] = [:]
        if let title = request.title { input["title"] = .string(title) }
        if let description = request.description { input["description"] = .string(description) }
        if let priority = request.priority { input["priority"] = .int(priority.rawValue) }
        if let stateID = request.stateID { input["stateId"] = .string(stateID) }
        if let assigneeID = request.assigneeID { input["assigneeId"] = .string(assigneeID) }
        if let labelIDs = request.labelIDs {
            input["labelIds"] = .array(labelIDs.map { .string($0) })
        }
        let payload = try await execute(LinearQueries.issueUpdate,
                                        variables: ["id": .string(id), "input": .object(input)],
                                        payload: LinearIssueUpdateData.self)
        guard payload.issueUpdate.success, let issue = payload.issueUpdate.issue else {
            throw LinearError(message: "Failed to update issue")
        }
        return issue.toEntity()
    }

    // MARK: Public API — comments

    public func createComment(issueID: String, body: String) async throws -> Comment {
        let input: [String: GraphQLValue] = ["issueId": .string(issueID),
                                             "body": .string(body)]
        let payload = try await execute(LinearQueries.commentCreate,
                                        variables: ["input": .object(input)],
                                        payload: LinearCommentCreateData.self)
        guard payload.commentCreate.success, let comment = payload.commentCreate.comment else {
            throw LinearError(message: "Failed to create comment")
        }
        return comment.toEntity()
    }

    public func listComments(issueID: String, first: Int) async throws -> [Comment] {
        let payload = try await execute(LinearQueries.commentsByIssue,
                                        variables: ["issueId": .string(issueID),
                                                    "first": .int(first)],
                                        payload: LinearCommentsData.self)
        return payload.comments.nodes.map { $0.toEntity() }
    }
}

// MARK: - GraphQL execution

private extension LinearAPIClient {
    func execute<Payload: Decodable & Sendable>(_ query: String,
                                                variables: [String: GraphQLValue] = [:],
                                                payload _: Payload.Type) async throws -> Payload {
        let body = try makeBody(query: query, variables: variables)
        let request = HTTPRequest(method: .post,
                                  url: endpoint,
                                  headers: defaultHeaders,
                                  body: body)
        do {
            let response = try await http.send(request)
            return try decodeEnvelope(response.body, as: Payload.self)
        } catch let error as LinearError {
            throw error
        } catch let error as HTTPError {
            throw LinearError(statusCode: error.statusCode, message: "Linear API error: \(error)")
        }
    }

    func makeBody(query: String, variables: [String: GraphQLValue]) throws -> Data {
        let payload: [String: GraphQLValue] = variables.isEmpty
            ? ["query": .string(query)]
            : ["query": .string(query), "variables": .object(variables)]
        return try encoder.encode(payload)
    }

    func decodeEnvelope<Payload: Decodable & Sendable>(_ data: Data, as _: Payload.Type) throws -> Payload {
        let envelope = try decoder.decode(GraphQLEnvelope<Payload>.self, from: data)
        if let errors = envelope.errors, !errors.isEmpty {
            throw LinearError(statusCode: nil,
                              message: errors.first?.message ?? "GraphQL error",
                              graphQLErrors: errors.map(\.message))
        }
        guard let data = envelope.data else {
            throw LinearError(message: "Linear response had no data payload")
        }
        return data
    }

    var defaultHeaders: [String: String] {
        ["Authorization": apiKey, "Content-Type": "application/json"]
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601WithFractional
        return decoder
    }
}

// MARK: - ISO8601 with fractional seconds

private extension JSONDecoder.DateDecodingStrategy {
    static var iso8601WithFractional: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            let withFractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
            let basic = Date.ISO8601FormatStyle()
            if let date = try? Date(raw, strategy: withFractional) {
                return date
            }
            if let date = try? Date(raw, strategy: basic) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container,
                                                   debugDescription: "Invalid ISO8601 date: \(raw)")
        }
    }
}
