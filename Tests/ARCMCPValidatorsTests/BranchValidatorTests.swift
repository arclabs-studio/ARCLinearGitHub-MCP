//
//  BranchValidatorTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPValidators

// MARK: - BranchValidator validation

@Suite(.tags(.unit, .critical))
struct BranchValidatorValidateTests {
    @Test("feature branch with issue id parses every component") func featureWithIssueID() {
        let sut = BranchValidator.validate("feature/PROJ-123-user-auth")
        #expect(sut.isValid)
        #expect(sut.branchType == .feature)
        #expect(sut.issueID == "PROJ-123")
        #expect(sut.description == "user-auth")
        #expect(sut.error == nil)
    }

    @Test("bugfix branch with issue id parses every component") func bugfixWithIssueID() {
        let sut = BranchValidator.validate("bugfix/PROJ-456-map-crash")
        #expect(sut.isValid)
        #expect(sut.branchType == .bugfix)
        #expect(sut.issueID == "PROJ-456")
        #expect(sut.description == "map-crash")
    }

    @Test("hotfix branch with issue id parses correctly") func hotfixBranch() {
        let sut = BranchValidator.validate("hotfix/PROJ-789-auth-fix")
        #expect(sut.isValid)
        #expect(sut.branchType == .hotfix)
        #expect(sut.issueID == "PROJ-789")
    }

    @Test("docs branch without issue id is valid") func docsWithoutIssue() {
        let sut = BranchValidator.validate("docs/update-readme")
        #expect(sut.isValid)
        #expect(sut.branchType == .docs)
        #expect(sut.issueID == nil)
        #expect(sut.description == "update-readme")
    }

    @Test("spike branch without issue id is valid") func spikeWithoutIssue() {
        let sut = BranchValidator.validate("spike/swiftui-animations")
        #expect(sut.isValid)
        #expect(sut.branchType == .spike)
        #expect(sut.description == "swiftui-animations")
    }

    @Test("release branch without issue id is valid") func releaseWithoutIssue() {
        let sut = BranchValidator.validate("release/1-2-0")
        #expect(sut.isValid)
        #expect(sut.branchType == .release)
        #expect(sut.description == "1-2-0")
    }

    @Test("empty string is rejected") func emptyName() {
        let sut = BranchValidator.validate("")
        #expect(!sut.isValid)
        #expect(sut.error == "Branch name cannot be empty")
    }

    @Test("reserved branch names are rejected", arguments: ["main", "master", "develop", "HEAD"])
    func reservedNames(_ name: String) {
        let sut = BranchValidator.validate(name)
        #expect(!sut.isValid)
        #expect(sut.error?.contains("reserved branch name") == true)
    }

    @Test("no type prefix triggers helpful error") func noTypePrefix() {
        let sut = BranchValidator.validate("my-branch")
        #expect(!sut.isValid)
        #expect(sut.error?.contains("type prefix") == true)
    }

    @Test("unknown type triggers helpful error") func unknownType() {
        let sut = BranchValidator.validate("unknown/some-branch")
        #expect(!sut.isValid)
        #expect(sut.error?.contains("Invalid branch type 'unknown'") == true)
    }

    @Test("uppercase in description fails validation") func uppercaseDescription() {
        let sut = BranchValidator.validate("feature/PROJ-123-UserAuth")
        #expect(!sut.isValid)
    }

    @Test("suggestions are produced for invalid free-form names") func suggestionsProduced() {
        let sut = BranchValidator.validate("my feature branch")
        #expect(!sut.isValid)
        #expect(!sut.suggestions.isEmpty)
    }
}

// MARK: - BranchValidator parse

@Suite(.tags(.unit))
struct BranchValidatorParseTests {
    @Test("parses full branch into components") func parseFull() {
        let (type, issueID, description) = BranchValidator.parse("feature/PROJ-123-user-auth")
        #expect(type == .feature)
        #expect(issueID == "PROJ-123")
        #expect(description == "user-auth")
    }

    @Test("parses branch without issue id") func parseWithoutIssue() {
        let (type, issueID, description) = BranchValidator.parse("docs/update-readme")
        #expect(type == .docs)
        #expect(issueID == nil)
        #expect(description == "update-readme")
    }

    @Test("invalid branch returns nil components") func parseInvalid() {
        let (type, issueID, description) = BranchValidator.parse("invalid")
        #expect(type == nil)
        #expect(issueID == nil)
        #expect(description == nil)
    }
}

// MARK: - BranchValidator generate

@Suite(.tags(.unit, .critical))
struct BranchValidatorGenerateTests {
    @Test("generates with issue id") func generateWithIssueID() throws {
        let result = try BranchValidator.generate(type: .feature,
                                                  description: "user auth",
                                                  issueID: "PROJ-123")
        #expect(result == "feature/PROJ-123-user-auth")
    }

    @Test("generates without issue id") func generateWithoutIssueID() throws {
        let result = try BranchValidator.generate(type: .docs, description: "update readme")
        #expect(result == "docs/update-readme")
    }

    @Test("normalises description (case, spaces, punctuation)") func generateNormalisesDescription() throws {
        let result = try BranchValidator.generate(type: .feature,
                                                  description: "Add User Auth Feature!",
                                                  issueID: "PROJ-123")
        #expect(result == "feature/PROJ-123-add-user-auth-feature")
    }

    @Test("empty description throws emptyDescription") func emptyDescriptionThrows() {
        #expect(throws: BranchValidatorError.emptyDescription) {
            try BranchValidator.generate(type: .feature, description: "")
        }
    }

    @Test("malformed issue id throws invalidIssueID") func malformedIssueIDThrows() {
        #expect(throws: BranchValidatorError.invalidIssueID("invalid-id")) {
            try BranchValidator.generate(type: .feature, description: "test", issueID: "invalid-id")
        }
    }

    @Test("special characters get stripped") func specialCharacters() throws {
        let result = try BranchValidator.generate(type: .feature,
                                                  description: "add @mentions & #hashtags!")
        #expect(result == "feature/add-mentions-hashtags")
    }

    @Test("collapses repeated hyphens") func collapseHyphens() throws {
        let result = try BranchValidator.generate(type: .feature,
                                                  description: "fix---multiple---hyphens")
        #expect(result == "feature/fix-multiple-hyphens")
    }

    @Test("description that normalises to empty throws invalidDescription") func descriptionAllStripped() {
        #expect(throws: BranchValidatorError.invalidDescription) {
            try BranchValidator.generate(type: .feature, description: "@@@!!!")
        }
    }
}

// MARK: - Enum metadata

@Suite(.tags(.unit))
struct BranchTypeMetadataTests {
    @Test("pullRequestPrefix is the type in upper case") func pullRequestPrefix() {
        #expect(BranchType.feature.pullRequestPrefix == "FEATURE")
        #expect(BranchType.bugfix.pullRequestPrefix == "BUGFIX")
        #expect(BranchType.hotfix.pullRequestPrefix == "HOTFIX")
        #expect(BranchType.docs.pullRequestPrefix == "DOCS")
        #expect(BranchType.spike.pullRequestPrefix == "SPIKE")
        #expect(BranchType.release.pullRequestPrefix == "RELEASE")
    }

    @Test("allCases covers every type") func allCases() {
        #expect(BranchType.allCases.count == 6)
    }
}
