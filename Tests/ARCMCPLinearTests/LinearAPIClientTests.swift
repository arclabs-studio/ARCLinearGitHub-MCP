//
//  LinearAPIClientTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPModels
import ARCMCPNetworking
import Foundation
import Testing
@testable import ARCMCPLinear

// MARK: - LinearAPIClient — query payload + response mapping

@Suite(.tags(.unit), .serialized) struct LinearReadEndpointsTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("getViewer decodes the authenticated user") func getViewer() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"viewer":{"id":"u1","name":"Ada","email":"ada@x.com","displayName":"ada"}}}
            """)
        }
        let viewer = try await LinearTestHelpers.makeClient().getViewer()
        #expect(viewer.id == "u1")
        #expect(viewer.name == "Ada")
        #expect(viewer.email == "ada@x.com")
        #expect(viewer.displayName == "ada")
    }

    @Test("listTeams decodes team nodes") func listTeams() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"teams":{"nodes":[
              {"id":"t1","name":"Platform","key":"PLAT"},
              {"id":"t2","name":"Mobile","key":"MOB"}
            ]}}}
            """)
        }
        let teams = try await LinearTestHelpers.makeClient().listTeams()
        #expect(teams.count == 2)
        #expect(teams[0].key == "PLAT")
        #expect(teams[1].key == "MOB")
    }

    @Test("getTeam(byKey:) is case-insensitive") func getTeamByKey() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"teams":{"nodes":[{"id":"t1","name":"Platform","key":"PLAT"}]}}}
            """)
        }
        let team = try await LinearTestHelpers.makeClient().getTeam(byKey: "plat")
        #expect(team?.key == "PLAT")
    }

    @Test("listLabels decodes label nodes") func listLabels() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"issueLabels":{"nodes":[{"id":"l1","name":"bug","color":"#f00"}]}}}
            """)
        }
        let labels = try await LinearTestHelpers.makeClient().listLabels(teamID: "t1")
        #expect(labels == [Label(id: "l1", name: "bug", color: "#f00")])
    }

    @Test("listUsers decodes user nodes") func listUsers() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"users":{"nodes":[{"id":"u1","name":"Ada"}]}}}
            """)
        }
        let users = try await LinearTestHelpers.makeClient().listUsers()
        #expect(users == [LinearUser(id: "u1", name: "Ada")])
    }
}

// MARK: - Issues

@Suite(.tags(.unit, .critical), .serialized) struct LinearIssuesTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("listIssues sends the filter as a GraphQL variable and maps nested labels") func listIssues() async throws {
        let captured = ThreadSafeBox<Data>()
        StubURLProtocol.register { request in
            if let body = request.bodyOrStream() { captured.set(body) }
            return LinearTestHelpers.okResponse(json: Self.issuesJSON)
        }
        let issues = try await LinearTestHelpers.makeClient()
            .listIssues(teamKey: "PLAT", state: "In Progress", first: 10)
        #expect(issues.count == 1)
        #expect(issues[0].identifier == "PLAT-7")
        #expect(issues[0].labels.map(\.name) == ["bug"])
        #expect(issues[0].state?.name == "In Progress")
        let request = try JSONDecoder().decode(IssuesRequestBody.self, from: #require(captured.get()))
        #expect(request.query.contains("$filter: IssueFilter!"))
        #expect(request.query.contains("filter: $filter"))
        #expect(request.variables.first == 10)
        #expect(request.variables.filter.team.key.eq == "PLAT")
        #expect(request.variables.filter.state?.name.eq == "In Progress")
    }

    @Test("listIssues keeps quotes in user input inside the variables, not the query") func listIssuesEscapesInput()
    async throws {
        let captured = ThreadSafeBox<Data>()
        StubURLProtocol.register { request in
            if let body = request.bodyOrStream() { captured.set(body) }
            return LinearTestHelpers.okResponse(json: Self.issuesJSON)
        }
        let hostile = "PLAT\" } }, id: { neq: \""
        _ = try await LinearTestHelpers.makeClient().listIssues(teamKey: hostile)
        let request = try JSONDecoder().decode(IssuesRequestBody.self, from: #require(captured.get()))
        #expect(!request.query.contains(hostile))
        #expect(request.variables.filter.team.key.eq == hostile)
        #expect(request.variables.filter.state == nil)
    }

    @Test("getIssue returns nil on 404 from upstream") func getIssueNotFound() async throws {
        StubURLProtocol.register { _ in
            guard let response = HTTPURLResponse(url: LinearTestHelpers.endpoint, statusCode: 404,
                                                 httpVersion: "HTTP/1.1",
                                                 headerFields: nil)
            else { preconditionFailure("Failed to make response") }
            return .success((response, Data("not found".utf8)))
        }
        let result = try await LinearTestHelpers.makeClient().getIssue(id: "missing")
        #expect(result == nil)
    }

    @Test("createIssue throws when upstream returns success=false") func createIssueFails() async {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"issueCreate":{"success":false,"issue":null}}}
            """)
        }
        await #expect(throws: LinearError.self) {
            try await LinearTestHelpers.makeClient().createIssue(CreateIssueRequest(title: "Hi", teamID: "t1"))
        }
    }

    @Test("createIssue returns mapped entity on success") func createIssueSucceeds() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"issueCreate":{"success":true,"issue":\(Self.singleIssueJSON)}}}
            """)
        }
        let issue = try await LinearTestHelpers.makeClient().createIssue(CreateIssueRequest(title: "Migrate",
                                                                                            teamID: "t1",
                                                                                            priority: .high))
        #expect(issue.identifier == "PLAT-7")
        #expect(issue.title == "Migrate to Swift")
        #expect(issue.priority == .high)
    }

    @Test("updateIssue returns mapped entity on success") func updateIssueSucceeds() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"issueUpdate":{"success":true,"issue":\(Self.singleIssueJSON)}}}
            """)
        }
        let issue = try await LinearTestHelpers.makeClient().updateIssue(id: "i1",
                                                                         request: UpdateIssueRequest(title: "Renamed"))
        #expect(issue.id == "i1")
    }

    @Test("searchIssue parses identifier and returns first issue") func searchIssue() async throws {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: Self.issuesJSON)
        }
        let issue = try await LinearTestHelpers.makeClient().searchIssue(identifier: "PLAT-7")
        #expect(issue?.identifier == "PLAT-7")
    }

    @Test("searchIssue returns nil on malformed identifier") func searchIssueBadIdentifier() async throws {
        let issue = try await LinearTestHelpers.makeClient().searchIssue(identifier: "notarealid")
        #expect(issue == nil)
    }

    // MARK: Fixtures

    static let singleIssueJSON: String = """
    {
      "id":"i1","identifier":"PLAT-7","title":"Migrate to Swift",
      "description":"Replace Python","priority":2,"priorityLabel":"High",
      "url":"https://linear.app/x","createdAt":"2026-05-10T10:00:00.000Z",
      "updatedAt":"2026-05-10T10:30:00.000Z",
      "state":{"id":"s1","name":"In Progress","type":"started","color":"#0f0"},
      "assignee":{"id":"u1","name":"Ada"},
      "labels":{"nodes":[{"id":"l1","name":"bug","color":"#f00"}]},
      "team":{"id":"t1","name":"Platform","key":"PLAT"}
    }
    """

    static let issuesJSON: String = """
    {"data":{"issues":{"nodes":[\(singleIssueJSON)]}}}
    """
}

// MARK: - GraphQL errors

@Suite(.tags(.unit), .serialized) struct LinearErrorEnvelopeTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("errors array surfaces as LinearError with messages") func graphQLErrorsBubble() async {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":null,"errors":[{"message":"forbidden"}]}
            """)
        }
        do {
            _ = try await LinearTestHelpers.makeClient().listTeams()
            Issue.record("expected throw")
        } catch let error as LinearError {
            #expect(error.message == "forbidden")
            #expect(error.graphQLErrors == ["forbidden"])
        } catch {
            Issue.record("unexpected: \(error)")
        }
    }

    @Test("invalid date string surfaces as decoding error wrapped in LinearError") func invalidDateRejected() async {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"issues":{"nodes":[{
              "id":"i1","identifier":"PLAT-7","title":"Hi",
              "description":null,"priority":3,"priorityLabel":"Normal",
              "url":null,"createdAt":"not-a-date","updatedAt":null,
              "state":null,"assignee":null,"labels":{"nodes":[]},"team":null
            }]}}}
            """)
        }
        await #expect(throws: Error.self) {
            try await LinearTestHelpers.makeClient().listIssues(teamKey: "PLAT")
        }
    }
}

// MARK: - Test helpers

/// Captures values across the `URLProtocol` boundary, which only crosses Sendable closures.
final class ThreadSafeBox<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value?

    func set(_ newValue: Value?) {
        lock.lock()
        value = newValue
        lock.unlock()
    }

    func get() -> Value? {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

/// Shape of the `issues` request body, mirroring Linear's `IssueFilter` input type.
private struct IssuesRequestBody: Decodable {
    struct Equals: Decodable { let eq: String }
    struct TeamFilter: Decodable { let key: Equals }
    struct StateFilter: Decodable { let name: Equals }
    struct Filter: Decodable {
        let team: TeamFilter
        let state: StateFilter?
    }

    struct Variables: Decodable {
        let first: Int
        let filter: Filter
    }

    let query: String
    let variables: Variables
}

private extension URLRequest {
    /// `URLProtocol` strips the `httpBody` and replaces it with `httpBodyStream`. Drain it
    /// synchronously for assertions.
    func bodyOrStream() -> Data? {
        if let body = httpBody { return body }
        guard let stream = httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: bufferSize)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data
    }
}
