//
//  GraphQLValue.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GraphQLValue

/// Minimal JSON-like value type used to build GraphQL `variables` payloads without
/// reaching for `Any` or `NSDictionary`. Encodes directly to JSON.
public indirect enum GraphQLValue: Sendable, Hashable, Encodable {
    case string(String)
    case int(Int)
    case bool(Bool)
    case array([GraphQLValue])
    case object([String: GraphQLValue])
    case null

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case let .string(value): try container.encode(value)
        case let .int(value): try container.encode(value)
        case let .bool(value): try container.encode(value)
        case let .array(values): try container.encode(values)
        case let .object(dict): try container.encode(dict)
        case .null: try container.encodeNil()
        }
    }
}
