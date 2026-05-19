//
//  Priority.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Priority

/// Linear issue priority level.
///
/// Mirrors the integer values used by the Linear GraphQL API:
/// `0` = none, `1` = urgent, `2` = high, `3` = normal, `4` = low.
public enum Priority: Int, Codable, Sendable, CaseIterable, Hashable {
    case noPriority = 0
    case urgent = 1
    case high = 2
    case normal = 3
    case low = 4

    /// Human-readable label used in tool responses.
    public var label: String {
        switch self {
        case .noPriority: "No priority"
        case .urgent: "Urgent"
        case .high: "High"
        case .normal: "Normal"
        case .low: "Low"
        }
    }
}
