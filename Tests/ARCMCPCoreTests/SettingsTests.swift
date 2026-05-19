//
//  SettingsTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation
import Testing
@testable import ARCMCPCore

// MARK: - SettingsTests

@Suite(.tags(.unit))
struct SettingsTests {
    @Test("required fields raise missingConfiguration") func missingFields() {
        let env = ["GITHUB_TOKEN": "x"]
        #expect(throws: MCPDomainError.missingConfiguration("GITHUB_ORG")) {
            _ = try Settings.fromEnvironment(env)
        }
    }

    @Test("either LINEAR_API_KEY or LINEAR_WORKSPACES must be set") func linearRequirement() {
        let env = baseEnv()
        #expect(throws: MCPDomainError.missingConfiguration("LINEAR_API_KEY or LINEAR_WORKSPACES")) {
            _ = try Settings.fromEnvironment(env)
        }
    }

    @Test("single-key form populates resolvedWorkspaces with default key") func singleKeyMode() throws {
        var env = baseEnv()
        env["LINEAR_API_KEY"] = "lin_api_test"
        let settings = try Settings.fromEnvironment(env)
        #expect(settings.resolvedWorkspaces == ["default": "lin_api_test"])
    }

    @Test("multi-workspace JSON is parsed into a dict") func workspacesJSON() throws {
        var env = baseEnv()
        env["LINEAR_WORKSPACES"] = #"{"a":"k1","b":"k2"}"#
        let settings = try Settings.fromEnvironment(env)
        #expect(settings.resolvedWorkspaces == ["a": "k1", "b": "k2"])
    }

    @Test("malformed workspaces JSON throws invalidInput") func malformedWorkspaces() {
        var env = baseEnv()
        env["LINEAR_WORKSPACES"] = "not-json"
        #expect(throws: MCPDomainError.self) {
            _ = try Settings.fromEnvironment(env)
        }
    }

    // MARK: Helpers

    private func baseEnv() -> [String: String] {
        ["GITHUB_TOKEN": "ghp_x",
         "GITHUB_ORG": "arclabs-studio",
         "DEFAULT_PROJECT": "PLAT",
         "DEFAULT_REPO": "MyApp"]
    }
}
