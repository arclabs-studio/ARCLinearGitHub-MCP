//
//  WorkspaceRegistryTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPModels
import ARCMCPNetworking
import Foundation
import os
import Testing
@testable import ARCMCPLinear

// MARK: - WorkspaceRegistryTests

@Suite(.tags(.unit, .critical), .serialized) struct WorkspaceRegistryTests {
    init() {
        StubURLProtocol.reset()
    }

    @Test("resolveClient(forTeamKey:) probes workspaces in order and caches the hit") func resolveTeam() async throws {
        let workspaceCounter = OSAllocatedUnfairLock<[String: Int]>(initialState: [:])
        StubURLProtocol.register { request in
            let key = request.value(forHTTPHeaderField: "Authorization") ?? ""
            workspaceCounter.withLock { $0[key, default: 0] += 1 }
            if key == "key-a" {
                return LinearTestHelpers.okResponse(json: """
                {"data":{"teams":{"nodes":[{"id":"t1","name":"Foo","key":"OTHER"}]}}}
                """)
            }
            return LinearTestHelpers.okResponse(json: """
            {"data":{"teams":{"nodes":[{"id":"t2","name":"Platform","key":"PLAT"}]}}}
            """)
        }
        let registry = WorkspaceRegistry(apiKeys: ["a": "key-a", "b": "key-b"],
                                         endpoint: LinearTestHelpers.endpoint,
                                         httpFactory: { Self.makeHTTP() })
        _ = try await registry.resolveClient(forTeamKey: "PLAT")
        _ = try await registry.resolveClient(forTeamKey: "PLAT") // cache hit
        let counts = workspaceCounter.withLock { $0 }
        #expect(counts["key-a"] == 1)
        #expect(counts["key-b"] == 1)
    }

    @Test("resolveClient(forTeamKey:) throws teamNotFound when no workspace owns the key")
    func resolveTeamMisses() async {
        StubURLProtocol.register { _ in
            LinearTestHelpers.okResponse(json: """
            {"data":{"teams":{"nodes":[]}}}
            """)
        }
        let registry = WorkspaceRegistry(apiKeys: ["a": "key-a"],
                                         endpoint: LinearTestHelpers.endpoint,
                                         httpFactory: { Self.makeHTTP() })
        do {
            _ = try await registry.resolveClient(forTeamKey: "PLAT")
            Issue.record("expected error")
        } catch let error as MCPDomainError {
            #expect(error == .teamNotFound("PLAT"))
        } catch {
            Issue.record("unexpected: \(error)")
        }
    }

    @Test("resolveClient(forIssue:) rejects malformed identifiers") func resolveIssueMalformed() async {
        let registry = WorkspaceRegistry(apiKeys: ["a": "key-a"],
                                         endpoint: LinearTestHelpers.endpoint)
        await #expect(throws: MCPDomainError.self) {
            _ = try await registry.resolveClient(forIssue: "bad")
        }
    }

    @Test("client(forWorkspace:) returns same instance on second call (cache)") func clientCached() async throws {
        let registry = WorkspaceRegistry(apiKeys: ["a": "key-a"],
                                         endpoint: LinearTestHelpers.endpoint,
                                         httpFactory: { Self.makeHTTP() })
        let first = try await registry.client(forWorkspace: "a")
        let second = try await registry.client(forWorkspace: "a")
        #expect(first === second)
    }

    @Test("listAllWorkspacesWithTeams aggregates teams across workspaces") func listAll() async {
        StubURLProtocol.register { request in
            let key = request.value(forHTTPHeaderField: "Authorization") ?? ""
            if key == "key-a" {
                return LinearTestHelpers.okResponse(json: """
                {"data":{"teams":{"nodes":[{"id":"t1","name":"Plat","key":"PLAT"}]}}}
                """)
            }
            return LinearTestHelpers.okResponse(json: """
            {"data":{"teams":{"nodes":[{"id":"t2","name":"Mob","key":"MOB"}]}}}
            """)
        }
        let registry = WorkspaceRegistry(apiKeys: ["a": "key-a", "b": "key-b"],
                                         endpoint: LinearTestHelpers.endpoint,
                                         httpFactory: { Self.makeHTTP() })
        let workspaces = await registry.listAllWorkspacesWithTeams()
        #expect(workspaces.count == 2)
        #expect(workspaces.contains { $0.name == "a" && $0.teams.contains { $0.key == "PLAT" } })
        #expect(workspaces.contains { $0.name == "b" && $0.teams.contains { $0.key == "MOB" } })
    }

    static func makeHTTP() -> HTTPClient {
        HTTPClient(session: StubURLSession.make(),
                   retryPolicy: .none,
                   timeout: 5,
                   sleeper: { _ in })
    }
}
