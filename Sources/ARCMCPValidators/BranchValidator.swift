//
//  BranchValidator.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - BranchValidator

/// Validates and generates ARC-compliant Git branch names.
///
/// Pure, stateless façade — every method is a static port of the corresponding
/// function in `validators/branch.py`.
public enum BranchValidator {
    // MARK: Public API

    public static func validate(_ branchName: String) -> BranchValidationResult {
        guard !branchName.isEmpty else {
            return .init(isValid: false, error: "Branch name cannot be empty")
        }
        if NamingStandards.reservedBranchNames.contains(branchName) {
            return .init(isValid: false, error: "'\(branchName)' is a reserved branch name")
        }
        guard let match = matchPattern(branchName) else {
            return invalidResult(for: branchName)
        }
        return .init(isValid: true,
                     branchType: BranchType(rawValue: match.type),
                     issueID: match.issueID,
                     description: match.description)
    }

    public static func parse(_ branchName: String) -> (type: BranchType?, issueID: String?, description: String?) {
        let result = validate(branchName)
        return (result.branchType, result.issueID, result.description)
    }

    public static func generate(type: BranchType,
                                description: String,
                                issueID: String? = nil) throws -> String {
        guard !description.isEmpty else {
            throw BranchValidatorError.emptyDescription
        }
        if let issueID, !matches(issueID, NamingStandards.issueIDPattern) {
            throw BranchValidatorError.invalidIssueID(issueID)
        }
        let normalized = normalize(description: description)
        guard !normalized.isEmpty else {
            throw BranchValidatorError.invalidDescription
        }
        if let issueID {
            return "\(type.rawValue)/\(issueID)-\(normalized)"
        }
        return "\(type.rawValue)/\(normalized)"
    }
}

// MARK: - Errors

public enum BranchValidatorError: Error, Sendable, Equatable {
    case emptyDescription
    case invalidDescription
    case invalidIssueID(String)
}

// MARK: - Pattern matching

private extension BranchValidator {
    struct PatternMatch {
        let type: String
        let issueID: String?
        let description: String
    }

    static func matchPattern(_ value: String) -> PatternMatch? {
        guard let regex = try? NSRegularExpression(pattern: NamingStandards.branchPattern) else { return nil }
        let range = NSRange(value.startIndex ..< value.endIndex, in: value)
        guard let match = regex.firstMatch(in: value, range: range) else { return nil }
        guard let typeRange = Range(match.range(at: 1), in: value) else { return nil }
        guard let descriptionRange = Range(match.range(at: 3), in: value) else { return nil }
        var issueID: String?
        if match.range(at: 2).location != NSNotFound,
           let issueRange = Range(match.range(at: 2), in: value) {
            issueID = String(value[issueRange])
        }
        return PatternMatch(type: String(value[typeRange]),
                            issueID: issueID,
                            description: String(value[descriptionRange]))
    }

    static func matches(_ value: String, _ pattern: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return false }
        let range = NSRange(value.startIndex ..< value.endIndex, in: value)
        return regex.firstMatch(in: value, range: range) != nil
    }
}

// MARK: - Error messages + suggestions

private extension BranchValidator {
    static func invalidResult(for branchName: String) -> BranchValidationResult {
        let suggestions = generateSuggestions(for: branchName)
        let error: String
        if !branchName.contains("/") {
            error = "Branch name must include a type prefix (e.g., feature/, bugfix/)"
        } else {
            let prefix = String(branchName.split(separator: "/", omittingEmptySubsequences: false)[0])
            if BranchType(rawValue: prefix) == nil {
                let valid = BranchType.allCases.map(\.rawValue).sorted().joined(separator: ", ")
                error = "Invalid branch type '\(prefix)'. Valid types: \(valid)"
            } else {
                error = "Branch name format is invalid."
                    + " Expected: <type>/<issue-id>-<description> or <type>/<description>"
            }
        }
        return .init(isValid: false, error: error, suggestions: suggestions)
    }

    static func generateSuggestions(for branchName: String) -> [String] {
        var suggestions: [String] = []
        let separated = branchName
            .replacingOccurrences(of: "_", with: "/")
            .replacingOccurrences(of: " ", with: "/")
        let parts = separated.split(separator: "/", omittingEmptySubsequences: false)
        if parts.count >= 2 {
            let potentialType = String(parts[0]).lowercased()
            let rest = parts.dropFirst().joined(separator: "-")
            for valid in BranchType.allCases {
                let prefixLength = min(3, valid.rawValue.count)
                let typePrefix = String(valid.rawValue.prefix(prefixLength))
                if potentialType.hasPrefix(typePrefix) {
                    let normalized = normalize(description: rest)
                    if !normalized.isEmpty {
                        suggestions.append("\(valid.rawValue)/\(normalized)")
                    }
                    break
                }
            }
        }
        if suggestions.isEmpty {
            let normalized = normalize(description: branchName)
            if !normalized.isEmpty {
                suggestions.append("feature/\(normalized)")
                suggestions.append("bugfix/\(normalized)")
            }
        }
        return Array(suggestions.prefix(3))
    }
}

// MARK: - Normalisation

public extension BranchValidator {
    /// Lowercase, collapse whitespace/underscores to hyphens, strip everything else,
    /// collapse repeated hyphens and trim. Mirrors `_normalize_description` in Python.
    static func normalize(description: String) -> String {
        var normalized = description.lowercased()
        normalized = normalized.replacingOccurrences(of: "[\\s_]+", with: "-", options: .regularExpression)
        normalized = normalized.replacingOccurrences(of: "[^a-z0-9-]", with: "", options: .regularExpression)
        normalized = normalized.replacingOccurrences(of: "-+", with: "-", options: .regularExpression)
        normalized = normalized.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return normalized
    }
}
