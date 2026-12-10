//
//  MCPServerIntegrationTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

import ARCMCPMocks
import Foundation
import MCP
import Testing
@testable import ARCMCPCore

// MARK: - Real Client <-> real Server over InMemoryTransport

@Suite(.tags(.integration, .critical))
struct MCPServerIntegrationTests {
    // MARK: Helpers

    private struct SUT {
        let client: Client
        let server: Server
        let clientTransport: any Transport

        func connect() async throws -> Initialize.Result {
            try await client.connect(transport: clientTransport)
        }

        func tearDown() async {
            await client.disconnect()
            await server.stop()
        }
    }

    private func makeSUT() async throws -> SUT {
        let server = await ServerFactory.makeServer(dependencies: .mock())
        let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
        try await server.start(transport: serverTransport)
        let client = Client(name: "ARCMCPCoreTests", version: "0.0.1")
        return SUT(client: client, server: server, clientTransport: clientTransport)
    }

    // MARK: Tests

    @Test("initialize succeeds and reports the server identity") func initialize() async throws {
        // Given
        let sut = try await makeSUT()

        // When
        let result = try await sut.connect()

        // Then
        #expect(result.serverInfo.name == "ARCLinearGitHub-MCP")
        #expect(result.serverInfo.version == "1.2.0")

        await sut.tearDown()
    }

    @Test("tools/list returns exactly the 21 registered tools") func listTools() async throws {
        // Given
        let sut = try await makeSUT()
        _ = try await sut.connect()
        let expected: Set = ["linear_list_issues", "linear_get_issue", "linear_create_issue",
                             "linear_update_issue", "linear_list_states", "linear_list_labels",
                             "linear_list_workspaces", "linear_create_comment", "linear_list_comments",
                             "github_list_branches", "github_create_branch", "github_list_prs",
                             "github_create_pr", "github_get_pr", "github_get_default_branch",
                             "workflow_start_feature", "workflow_validate_branch_name",
                             "workflow_validate_commit_message", "workflow_generate_branch_name",
                             "workflow_generate_commit_message", "workflow_get_conventions"]

        // When
        let (tools, _) = try await sut.client.listTools()

        // Then
        #expect(Set(tools.map(\.name)) == expected)
        #expect(tools.count == 21)

        await sut.tearDown()
    }

    @Test("tools/call dispatches to the handler and returns structured content") func callTool() async throws {
        // Given
        let sut = try await makeSUT()
        _ = try await sut.connect()

        // When
        let arguments: [String: Value] = ["branch_name": .string("feature/PLAT-1-add-thing")]
        let context: RequestContext<CallTool.Result> = try await sut.client
            .callTool(name: "workflow_validate_branch_name",
                      arguments: arguments)
        let result = try await context.value

        // Then
        #expect(result.isError != true)
        guard case let .object(payload)? = result.structuredContent else {
            Issue.record("structuredContent is not an object: \(String(describing: result.structuredContent))")
            await sut.tearDown()
            return
        }
        #expect(payload["is_valid"] == .bool(true))

        await sut.tearDown()
    }

    @Test("tools/call with an unknown tool is flagged as an error") func unknownTool() async throws {
        // Given
        let sut = try await makeSUT()
        _ = try await sut.connect()

        // When
        let (_, isError) = try await sut.client.callTool(name: "does_not_exist", arguments: nil)

        // Then
        #expect(isError == true)

        await sut.tearDown()
    }
}
