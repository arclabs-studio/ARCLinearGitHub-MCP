//
//  JSONSchema.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - JSONSchema helpers

/// Builders that emit JSON-Schema-shaped `MCP.Value` documents for tool input declarations.
enum JSONSchema {
    static func object(properties: KeyValuePairs<String, Value>,
                       required: [String] = []) -> Value {
        var schema: [String: Value] = ["type": .string("object"),
                                       "properties": .object(properties
                                           .reduce(into: [String: Value]()) { $0[$1.key] = $1.value })]
        if !required.isEmpty {
            schema["required"] = .array(required.map { .string($0) })
        }
        return .object(schema)
    }

    static func string(description: String? = nil, enum values: [String]? = nil) -> Value {
        var dict: [String: Value] = ["type": .string("string")]
        if let description { dict["description"] = .string(description) }
        if let values { dict["enum"] = .array(values.map { .string($0) }) }
        return .object(dict)
    }

    static func integer(description: String? = nil, minimum: Int? = nil, maximum: Int? = nil) -> Value {
        var dict: [String: Value] = ["type": .string("integer")]
        if let description { dict["description"] = .string(description) }
        if let minimum { dict["minimum"] = .int(minimum) }
        if let maximum { dict["maximum"] = .int(maximum) }
        return .object(dict)
    }

    static func boolean(description: String? = nil) -> Value {
        var dict: [String: Value] = ["type": .string("boolean")]
        if let description { dict["description"] = .string(description) }
        return .object(dict)
    }

    static func array(items: Value, description: String? = nil) -> Value {
        var dict: [String: Value] = ["type": .string("array"), "items": items]
        if let description { dict["description"] = .string(description) }
        return .object(dict)
    }
}
