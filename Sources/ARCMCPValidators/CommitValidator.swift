//
//  CommitValidator.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - CommitValidator

/// Validates Conventional-Commit subjects and offers correction suggestions.
///
/// Verbatim port of `validators/commit.py`.
public enum CommitValidator {
    // MARK: Public API

    public static func validate(_ message: String) -> CommitValidationResult {
        guard !message.isEmpty else {
            return .init(isValid: false, error: "Commit message cannot be empty")
        }
        let firstLine = message
            .split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            .first
            .map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        guard !firstLine.isEmpty else {
            return .init(isValid: false, error: "Commit message cannot be empty")
        }
        if firstLine.count > NamingStandards.maxCommitSubjectLength {
            return .init(isValid: false,
                         error: "Commit message too long (\(firstLine.count) chars)."
                             + " Maximum is \(NamingStandards.maxCommitSubjectLength) characters.")
        }
        guard let parts = matchPattern(firstLine) else {
            return invalidResult(for: firstLine)
        }
        return refineSubject(parts: parts)
    }

    public static func parse(_ message: String) -> (type: CommitType?, scope: String?, subject: String?) {
        let result = validate(message)
        return (result.commitType, result.scope, result.subject)
    }

    public static func generate(type: CommitType,
                                subject: String,
                                scope: String? = nil) throws -> String {
        guard !subject.isEmpty else { throw CommitValidatorError.emptySubject }
        var normalized = subject.trimmingCharacters(in: .whitespaces)
        if let first = normalized.first, first.isUppercase {
            normalized = first.lowercased() + normalized.dropFirst()
        }
        if normalized.hasSuffix(".") {
            normalized = String(normalized.dropLast())
        }
        if let scope, !scope.isEmpty {
            return "\(type.rawValue)(\(scope)): \(normalized)"
        }
        return "\(type.rawValue): \(normalized)"
    }
}

// MARK: - Errors

public enum CommitValidatorError: Error, Sendable, Equatable {
    case emptySubject
}

// MARK: - Subject refinement

private extension CommitValidator {
    struct ParsedCommit {
        let type: CommitType
        let scope: String?
        let subject: String
    }

    static func refineSubject(parts: ParsedCommit) -> CommitValidationResult {
        if let first = parts.subject.first, first.isUppercase {
            let suggestion = formatSuggestion(parts: parts, subject: parts.subject.lowercasedFirst)
            return .init(isValid: false,
                         commitType: parts.type,
                         scope: parts.scope,
                         subject: parts.subject,
                         error: "Subject should start with lowercase letter",
                         suggestions: [suggestion])
        }
        if parts.subject.hasSuffix(".") {
            let trimmed = String(parts.subject.dropLast())
            let suggestion = formatSuggestion(parts: parts, subject: trimmed)
            return .init(isValid: false,
                         commitType: parts.type,
                         scope: parts.scope,
                         subject: parts.subject,
                         error: "Subject should not end with a period",
                         suggestions: [suggestion])
        }
        return .init(isValid: true, commitType: parts.type, scope: parts.scope, subject: parts.subject)
    }

    static func formatSuggestion(parts: ParsedCommit, subject: String) -> String {
        if let scope = parts.scope, !scope.isEmpty {
            "\(parts.type.rawValue)(\(scope)): \(subject)"
        } else {
            "\(parts.type.rawValue): \(subject)"
        }
    }
}

// MARK: - Pattern matching

private extension CommitValidator {
    static func matchPattern(_ value: String) -> ParsedCommit? {
        guard let regex = try? NSRegularExpression(pattern: NamingStandards.commitPattern) else { return nil }
        let range = NSRange(value.startIndex ..< value.endIndex, in: value)
        guard let match = regex.firstMatch(in: value, range: range) else { return nil }
        guard let typeRange = Range(match.range(at: 1), in: value),
              let type = CommitType(rawValue: String(value[typeRange])) else { return nil }
        guard let subjectRange = Range(match.range(at: 3), in: value) else { return nil }
        var scope: String?
        if match.range(at: 2).location != NSNotFound,
           let scopeRange = Range(match.range(at: 2), in: value) {
            scope = String(value[scopeRange])
        }
        return ParsedCommit(type: type, scope: scope, subject: String(value[subjectRange]))
    }
}

// MARK: - Error messaging + suggestions

private extension CommitValidator {
    static func invalidResult(for line: String) -> CommitValidationResult {
        .init(isValid: false,
              error: errorMessage(for: line),
              suggestions: generateSuggestions(for: line))
    }

    static func errorMessage(for message: String) -> String {
        guard message.contains(":") else {
            return "Commit message must follow format: <type>(<scope>): <subject>"
        }
        let parts = message.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
        let typePart = String(parts[0]).trimmingCharacters(in: .whitespaces)
        let typeRegex = try? NSRegularExpression(pattern: #"^(\w+)(?:\(([^)]+)\))?$"#)
        let nsTypeRange = NSRange(typePart.startIndex ..< typePart.endIndex, in: typePart)
        let typeMatch = typeRegex?.firstMatch(in: typePart, range: nsTypeRange)
        guard let typeMatch,
              let captured = Range(typeMatch.range(at: 1), in: typePart) else {
            return "Invalid format before colon. Expected: <type> or <type>(<scope>)"
        }
        let potential = String(typePart[captured])
        if CommitType(rawValue: potential) == nil {
            let valid = CommitType.allCases.map(\.rawValue).sorted().joined(separator: ", ")
            return "Invalid commit type '\(potential)'. Valid types: \(valid)"
        }
        if parts.count > 1, String(parts[1]).trimmingCharacters(in: .whitespaces).isEmpty {
            return "Subject cannot be empty after the colon"
        }
        return "Commit message format is invalid. Expected: <type>(<scope>): <subject>"
    }

    static func generateSuggestions(for message: String) -> [String] {
        var suggestions: [String] = []
        if let matched = matchTypePrefix(message) {
            suggestions.append(matched)
        }
        if suggestions.isEmpty {
            suggestions.append(guessFromContent(message))
        }
        return Array(suggestions.prefix(3))
    }

    static func matchTypePrefix(_ message: String) -> String? {
        let lower = message.lowercased()
        for type in CommitType.allCases where lower.hasPrefix(type.rawValue) {
            var rest = String(message.dropFirst(type.rawValue.count))
                .trimmingCharacters(in: .whitespaces)
            if rest.hasPrefix(":") { rest = String(rest.dropFirst()).trimmingCharacters(in: .whitespaces) }
            if rest.hasPrefix("-") { rest = String(rest.dropFirst()).trimmingCharacters(in: .whitespaces) }
            guard !rest.isEmpty else { continue }
            var subject = rest.lowercasedFirst
            if subject.hasSuffix(".") { subject = String(subject.dropLast()) }
            return "\(type.rawValue): \(subject)"
        }
        return nil
    }

    static func guessFromContent(_ message: String) -> String {
        let lower = message.lowercased()
        let normalized = normalizeSubject(message)
        if Self.featKeywords.contains(where: lower.contains) { return "feat: \(normalized)" }
        if Self.fixKeywords.contains(where: lower.contains) { return "fix: \(normalized)" }
        if Self.docsKeywords.contains(where: lower.contains) { return "docs: \(normalized)" }
        if Self.refactorKeywords.contains(where: lower.contains) { return "refactor: \(normalized)" }
        return "chore: \(normalized)"
    }

    static let featKeywords: [String] = ["add", "new", "create", "implement"]
    static let fixKeywords: [String] = ["fix", "bug", "issue", "resolve"]
    static let docsKeywords: [String] = ["doc", "readme", "comment"]
    static let refactorKeywords: [String] = ["refactor", "clean", "simplify"]

    static func normalizeSubject(_ message: String) -> String {
        var working = message
        for type in CommitType.allCases where working.lowercased().hasPrefix(type.rawValue) {
            working = String(working.dropFirst(type.rawValue.count)).trimmingCharacters(in: .whitespaces)
            if working.hasPrefix(":") {
                working = String(working.dropFirst()).trimmingCharacters(in: .whitespaces)
            }
            break
        }
        if !working.isEmpty { working = working.lowercasedFirst }
        if working.hasSuffix(".") { working = String(working.dropLast()) }
        return working
    }
}

// MARK: - Helpers

private extension String {
    var lowercasedFirst: String {
        guard let first else { return self }
        return first.lowercased() + dropFirst()
    }
}
