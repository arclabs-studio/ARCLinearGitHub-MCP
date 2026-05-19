//
//  Settings.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation

// MARK: - Settings

/// Runtime configuration loaded from the process environment. Mirrors
/// `config/settings.py`. No-op-friendly defaults are documented, but Linear /
/// GitHub credentials are mandatory at construction time.
public struct Settings: Sendable, Hashable {
    // swiftlint:disable:next force_unwrapping
    public static let defaultLinearEndpoint: URL = .init(string: "https://api.linear.app/graphql")!
    // swiftlint:disable:next force_unwrapping
    public static let defaultGitHubBaseURL: URL = .init(string: "https://api.github.com")!

    public let linearAPIKey: String?
    public let linearWorkspaces: [String: String]
    public let linearEndpoint: URL
    public let githubToken: String
    public let githubOrganisation: String
    public let githubBaseURL: URL
    public let defaultProject: String
    public let defaultRepo: String
    public let requestTimeout: TimeInterval

    public init(linearAPIKey: String? = nil,
                linearWorkspaces: [String: String] = [:],
                linearEndpoint: URL = Settings.defaultLinearEndpoint,
                githubToken: String,
                githubOrganisation: String,
                githubBaseURL: URL = Settings.defaultGitHubBaseURL,
                defaultProject: String,
                defaultRepo: String,
                requestTimeout: TimeInterval = 30) {
        self.linearAPIKey = linearAPIKey
        self.linearWorkspaces = linearWorkspaces
        self.linearEndpoint = linearEndpoint
        self.githubToken = githubToken
        self.githubOrganisation = githubOrganisation
        self.githubBaseURL = githubBaseURL
        self.defaultProject = defaultProject
        self.defaultRepo = defaultRepo
        self.requestTimeout = requestTimeout
    }

    /// Resolved workspace → API key mapping. Falls back to `{"default": linearAPIKey}`
    /// when only the single-key form is configured.
    public var resolvedWorkspaces: [String: String] {
        if !linearWorkspaces.isEmpty { return linearWorkspaces }
        if let key = linearAPIKey { return ["default": key] }
        return [:]
    }
}

// MARK: - Environment loading

public extension Settings {
    /// Build settings from environment variables, raising `MCPDomainError.missingConfiguration`
    /// when a required variable is absent. Matches Python's required-field semantics.
    static func fromEnvironment(_ env: [String: String] = ProcessInfo.processInfo.environment) throws -> Settings {
        guard let token = env["GITHUB_TOKEN"], !token.isEmpty else {
            throw MCPDomainError.missingConfiguration("GITHUB_TOKEN")
        }
        guard let org = env["GITHUB_ORG"], !org.isEmpty else {
            throw MCPDomainError.missingConfiguration("GITHUB_ORG")
        }
        guard let project = env["DEFAULT_PROJECT"], !project.isEmpty else {
            throw MCPDomainError.missingConfiguration("DEFAULT_PROJECT")
        }
        guard let repo = env["DEFAULT_REPO"], !repo.isEmpty else {
            throw MCPDomainError.missingConfiguration("DEFAULT_REPO")
        }
        let workspaces = try parseWorkspaces(env["LINEAR_WORKSPACES"])
        let apiKey = env["LINEAR_API_KEY"].flatMap { $0.isEmpty ? nil : $0 }
        if workspaces.isEmpty, apiKey == nil {
            throw MCPDomainError.missingConfiguration("LINEAR_API_KEY or LINEAR_WORKSPACES")
        }
        let linearURL = env["LINEAR_API_URL"].flatMap(URL.init(string:)) ?? Settings.defaultLinearEndpoint
        let githubURL = env["GITHUB_API_URL"].flatMap(URL.init(string:)) ?? Settings.defaultGitHubBaseURL
        let timeout = env["REQUEST_TIMEOUT"].flatMap(TimeInterval.init) ?? 30
        return Settings(linearAPIKey: apiKey,
                        linearWorkspaces: workspaces,
                        linearEndpoint: linearURL,
                        githubToken: token,
                        githubOrganisation: org,
                        githubBaseURL: githubURL,
                        defaultProject: project,
                        defaultRepo: repo,
                        requestTimeout: timeout)
    }

    static func parseWorkspaces(_ raw: String?) throws -> [String: String] {
        guard let raw, !raw.isEmpty else { return [:] }
        guard let data = raw.data(using: .utf8) else {
            throw MCPDomainError.invalidInput("LINEAR_WORKSPACES is not valid UTF-8")
        }
        do {
            return try JSONDecoder().decode([String: String].self, from: data)
        } catch {
            throw MCPDomainError.invalidInput("LINEAR_WORKSPACES is not a valid JSON object")
        }
    }
}
