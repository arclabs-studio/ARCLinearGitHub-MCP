//
//  ResponseEnvelope.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - ResponseEnvelope

/// Helpers that emit the `{success: bool, ...}` shape used by every Python tool response.
public enum ResponseEnvelope {
    public static func success(_ fields: KeyValuePairs<String, Value> = [:]) -> Value {
        var dict: [String: Value] = ["success": .bool(true)]
        for (key, value) in fields {
            dict[key] = value
        }
        return .object(dict)
    }

    public static func failure(error: String, extra: KeyValuePairs<String, Value> = [:]) -> Value {
        var dict: [String: Value] = ["success": .bool(false), "error": .string(error)]
        for (key, value) in extra {
            dict[key] = value
        }
        return .object(dict)
    }

    /// Convert a JSON-shaped `Value` into the `CallTool` result format (text content +
    /// structured content, matching FastMCP behaviour).
    public static func callToolResult(_ value: Value) -> CallTool.Result {
        let json = jsonString(from: value)
        let structured: Value? = value
        return CallTool.Result(content: [.text(text: json, annotations: nil, _meta: nil)],
                               structuredContent: structured,
                               isError: isErrorEnvelope(value))
    }

    public static func errorResult(_ message: String) -> CallTool.Result {
        callToolResult(failure(error: message))
    }

    private static func jsonString(from value: Value) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        if let data = try? encoder.encode(value), let string = String(data: data, encoding: .utf8) {
            return string
        }
        return "{}"
    }

    private static func isErrorEnvelope(_ value: Value) -> Bool {
        guard case let .object(dict) = value else { return false }
        guard case let .bool(success) = dict["success"] ?? .null else { return false }
        return !success
    }
}
