//
//  WorkspaceRegistry.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - WorkspaceRegistry

/// Actor that lazily creates per-workspace `LinearAPIClient`s and caches team-key →
/// workspace mappings. Ports `clients/workspace_registry.py`.
public actor WorkspaceRegistry {
    // MARK: Public properties

    public let workspaceNames: [String]

    // MARK: Private properties

    private let apiKeys: [String: String]
    private let endpoint: URL
    private let httpFactory: @Sendable () -> HTTPClient
    private var clients: [String: LinearAPIClient] = [:]
    private var teamCache: [String: String] = [:]

    // MARK: Initializer

    public init(apiKeys: [String: String],
                endpoint: URL = LinearAPIClient.defaultEndpoint,
                httpFactory: @escaping @Sendable () -> HTTPClient = { HTTPClient() }) {
        self.apiKeys = apiKeys
        workspaceNames = Array(apiKeys.keys).sorted()
        self.endpoint = endpoint
        self.httpFactory = httpFactory
    }

    // MARK: Public API

    public func client(forWorkspace name: String) throws -> LinearAPIClient {
        if let cached = clients[name] { return cached }
        guard let apiKey = apiKeys[name] else {
            throw MCPDomainError.workspaceNotFound(name)
        }
        let client = LinearAPIClient(apiKey: apiKey, endpoint: endpoint, http: httpFactory())
        clients[name] = client
        return client
    }

    public func resolveClient(forTeamKey teamKey: String) async throws -> LinearAPIClient {
        let normalised = teamKey.uppercased()
        if let workspace = teamCache[normalised] {
            return try client(forWorkspace: workspace)
        }
        for name in workspaceNames {
            let candidate = try client(forWorkspace: name)
            do {
                if let team = try await candidate.getTeam(byKey: normalised) {
                    teamCache[team.key.uppercased()] = name
                    return candidate
                }
            } catch is LinearError {
                continue
            }
        }
        throw MCPDomainError.teamNotFound(teamKey)
    }

    public func resolveClient(forIssue identifier: String) async throws -> LinearAPIClient {
        let parts = identifier.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: true)
        guard parts.count == 2, parts[1].allSatisfy(\.isNumber), !parts[0].isEmpty else {
            throw MCPDomainError.invalidInput("Invalid issue identifier '\(identifier)'. Expected TEAM-123")
        }
        return try await resolveClient(forTeamKey: String(parts[0]))
    }

    public func listAllWorkspacesWithTeams() async -> [LinearWorkspace] {
        var result: [LinearWorkspace] = []
        for name in workspaceNames {
            do {
                let client = try self.client(forWorkspace: name)
                let teams = try await client.listTeams()
                for team in teams {
                    teamCache[team.key.uppercased()] = name
                }
                result.append(LinearWorkspace(name: name, teams: teams))
            } catch {
                result.append(LinearWorkspace(name: name, teams: []))
            }
        }
        return result
    }
}
