//
//  ValueBuilders.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - ValueBuilders

/// Helpers for assembling `MCP.Value` dictionaries with Python-compatible shape.
enum ValueBuilders {
    /// Build an `Value.object` from key/value pairs, preserving `nil` insertion as `Value.null`.
    static func object(_ pairs: KeyValuePairs<String, Value?>) -> Value {
        var dict: [String: Value] = [:]
        for (key, value) in pairs {
            dict[key] = value ?? .null
        }
        return .object(dict)
    }

    /// Merge two `.object` values. Right wins on key collision.
    static func merging(_ lhs: Value, _ rhs: Value) -> Value {
        guard case let .object(left) = lhs, case let .object(right) = rhs else {
            return rhs
        }
        return .object(left.merging(right) { _, new in new })
    }

    /// Convenience for ISO8601 dates with fractional seconds (Linear) or basic (GitHub).
    static func isoDate(_ date: Date?) -> Value {
        guard let date else { return .null }
        let style = Date.ISO8601FormatStyle.iso8601
            .year()
            .month()
            .day()
            .dateSeparator(.dash)
            .timeSeparator(.colon)
            .time(includingFractionalSeconds: true)
        let formatted = date.formatted(style)
        return .string(formatted)
    }

    /// Build a `Value.array` from a strings array, mapping to `.string`.
    static func strings(_ values: [String]) -> Value {
        .array(values.map { .string($0) })
    }
}
