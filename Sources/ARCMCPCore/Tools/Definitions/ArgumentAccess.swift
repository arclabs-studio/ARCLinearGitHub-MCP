//
//  ArgumentAccess.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation
import MCP

// MARK: - ArgumentAccess

/// Sugar for fishing typed values out of `[String: Value]?` tool arguments.
struct ArgumentAccess {
    let raw: [String: Value]

    init(_ raw: [String: Value]?) {
        self.raw = raw ?? [:]
    }

    func string(_ key: String) -> String? {
        guard case let .string(value) = raw[key] ?? .null else { return nil }
        return value
    }

    func requireString(_ key: String) throws -> String {
        guard let value = string(key), !value.isEmpty else {
            throw MCPDomainError.invalidInput("Missing required argument '\(key)'")
        }
        return value
    }

    func int(_ key: String) -> Int? {
        switch raw[key] ?? .null {
        case let .int(value): value
        case let .double(value): Int(value)
        default: nil
        }
    }

    func requireInt(_ key: String) throws -> Int {
        guard let value = int(key) else {
            throw MCPDomainError.invalidInput("Missing required argument '\(key)'")
        }
        return value
    }

    func bool(_ key: String) -> Bool? {
        guard case let .bool(value) = raw[key] ?? .null else { return nil }
        return value
    }

    func strings(_ key: String) -> [String]? {
        guard case let .array(values) = raw[key] ?? .null else { return nil }
        return values.compactMap {
            if case let .string(string) = $0 { return string }
            return nil
        }
    }

    func priority(_ key: String) -> Priority? {
        guard let raw = int(key) else { return nil }
        return Priority(rawValue: raw)
    }

    func pullRequestState(_ key: String, default fallback: PullRequestState) -> PullRequestState {
        guard let raw = string(key), let value = PullRequestState(rawValue: raw) else {
            return fallback
        }
        return value
    }
}
