//
//  CommitValidatorTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPValidators

// MARK: - CommitValidator validation

@Suite(.tags(.unit, .critical))
struct CommitValidatorValidateTests {
    @Test("valid feat with scope") func featWithScope() {
        let sut = CommitValidator.validate("feat(auth): add user authentication")
        #expect(sut.isValid)
        #expect(sut.commitType == .feat)
        #expect(sut.scope == "auth")
        #expect(sut.subject == "add user authentication")
        #expect(sut.error == nil)
    }

    @Test("valid fix with scope") func fixWithScope() {
        let sut = CommitValidator.validate("fix(map): resolve annotation crash")
        #expect(sut.isValid)
        #expect(sut.commitType == .fix)
        #expect(sut.scope == "map")
        #expect(sut.subject == "resolve annotation crash")
    }

    @Test("valid docs with scope") func docsWithScope() {
        let sut = CommitValidator.validate("docs(readme): update installation steps")
        #expect(sut.isValid)
        #expect(sut.commitType == .docs)
        #expect(sut.scope == "readme")
    }

    @Test("valid refactor without scope") func refactorWithoutScope() {
        let sut = CommitValidator.validate("refactor: simplify auth flow")
        #expect(sut.isValid)
        #expect(sut.commitType == .refactor)
        #expect(sut.scope == nil)
        #expect(sut.subject == "simplify auth flow")
    }

    @Test("every commit type validates", arguments: CommitType.allCases) func allCommitTypesValid(_ type: CommitType) {
        let sut = CommitValidator.validate("\(type.rawValue): test message")
        #expect(sut.isValid)
        #expect(sut.commitType == type)
    }

    @Test("empty string is rejected") func empty() {
        let sut = CommitValidator.validate("")
        #expect(!sut.isValid)
        #expect(sut.error == "Commit message cannot be empty")
    }

    @Test("no colon triggers format error") func noColon() {
        let sut = CommitValidator.validate("feat add something")
        #expect(!sut.isValid)
        #expect(sut.error?.lowercased().contains("format") == true)
    }

    @Test("unknown type triggers helpful error") func unknownType() {
        let sut = CommitValidator.validate("unknown: some message")
        #expect(!sut.isValid)
        #expect(sut.error?.contains("Invalid commit type 'unknown'") == true)
    }

    @Test("uppercase subject triggers correction with suggestion") func uppercaseSubject() {
        let sut = CommitValidator.validate("feat: Add new feature")
        #expect(!sut.isValid)
        #expect(sut.error?.lowercased().contains("lowercase") == true)
        #expect(!sut.suggestions.isEmpty)
        #expect(sut.suggestions.first == "feat: add new feature")
    }

    @Test("trailing period triggers correction with suggestion") func trailingPeriod() {
        let sut = CommitValidator.validate("feat: add new feature.")
        #expect(!sut.isValid)
        #expect(sut.error?.lowercased().contains("period") == true)
        #expect(sut.suggestions.first == "feat: add new feature")
    }

    @Test("over the 100-char limit is rejected") func tooLong() {
        let longSubject = String(repeating: "a", count: 100)
        let sut = CommitValidator.validate("feat: \(longSubject)")
        #expect(!sut.isValid)
        #expect(sut.error?.lowercased().contains("too long") == true)
    }

    @Test("multi-line message: only first line is validated") func multilineFirstLine() {
        let sut = CommitValidator.validate("feat: add feature\n\nLonger body")
        #expect(sut.isValid)
        #expect(sut.subject == "add feature")
    }

    @Test("suggestions are produced for free-form invalid messages") func suggestionsProduced() {
        let sut = CommitValidator.validate("Added new feature")
        #expect(!sut.isValid)
        #expect(!sut.suggestions.isEmpty)
    }
}

// MARK: - CommitValidator parse

@Suite(.tags(.unit))
struct CommitValidatorParseTests {
    @Test("parses full message into components") func parseFull() {
        let (type, scope, subject) = CommitValidator.parse("feat(auth): add user authentication")
        #expect(type == .feat)
        #expect(scope == "auth")
        #expect(subject == "add user authentication")
    }

    @Test("parses message without scope") func parseWithoutScope() {
        let (type, scope, subject) = CommitValidator.parse("fix: resolve crash")
        #expect(type == .fix)
        #expect(scope == nil)
        #expect(subject == "resolve crash")
    }

    @Test("invalid message returns nil components") func parseInvalid() {
        let (type, scope, subject) = CommitValidator.parse("invalid message")
        #expect(type == nil)
        #expect(scope == nil)
        #expect(subject == nil)
    }
}

// MARK: - CommitValidator generate

@Suite(.tags(.unit, .critical))
struct CommitValidatorGenerateTests {
    @Test("generates with scope") func generateWithScope() throws {
        let result = try CommitValidator.generate(type: .feat,
                                                  subject: "add user authentication",
                                                  scope: "auth")
        #expect(result == "feat(auth): add user authentication")
    }

    @Test("generates without scope") func generateWithoutScope() throws {
        let result = try CommitValidator.generate(type: .fix, subject: "resolve crash")
        #expect(result == "fix: resolve crash")
    }

    @Test("normalises only first letter + trailing period (Python parity)") func generateNormalisesSubject() throws {
        let result = try CommitValidator.generate(type: .feat, subject: "Add New Feature.")
        #expect(result == "feat: add New Feature")
    }

    @Test("empty subject throws emptySubject") func emptySubjectThrows() {
        #expect(throws: CommitValidatorError.emptySubject) {
            try CommitValidator.generate(type: .feat, subject: "")
        }
    }

    @Test("generates for every commit type", arguments: CommitType.allCases)
    func generateAllTypes(_ type: CommitType) throws {
        let result = try CommitValidator.generate(type: type, subject: "test message")
        #expect(result.hasPrefix("\(type.rawValue):"))
    }
}

// MARK: - Enum metadata

@Suite(.tags(.unit))
struct CommitTypeMetadataTests {
    @Test("all 11 commit types are present") func allCases() {
        #expect(CommitType.allCases.count == 11)
    }

    @Test("descriptions cover every type", arguments: CommitType.allCases)
    func descriptionsNonEmpty(_ type: CommitType) {
        #expect(!type.description.isEmpty)
    }

    @Test("specific descriptions match python config") func specificDescriptions() {
        #expect(CommitType.feat.description == "A new feature")
        #expect(CommitType.fix.description == "A bug fix")
        #expect(CommitType.revert.description == "Reverts a previous commit")
    }
}
