//
//  PullRequestTitleFormatterTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 16/12/2026.
//

import Testing
@testable import ARCMCPCore

// MARK: - PullRequestTitleFormatter

@Suite(.tags(.unit, .critical))
struct PullRequestTitleFormatterTests {
    @Test("prefixes the type and the issue id of the branch in brackets") func issueIDFromBranch() {
        // When
        let title = PullRequestTitleFormatter.format(branch: "feature/FVRS-145-restaurant-favorites",
                                                     title: "Add restaurant favorites",
                                                     explicitIssueID: nil)

        // Then
        #expect(title == "[FEATURE][FVRS-145] Add restaurant favorites")
    }

    @Test("explicit issue id wins over the one in the branch") func explicitIssueID() {
        // When
        let title = PullRequestTitleFormatter.format(branch: "bugfix/FVRS-145-login-crash",
                                                     title: "Fix login crash",
                                                     explicitIssueID: "FVRS-200")

        // Then
        #expect(title == "[BUGFIX][FVRS-200] Fix login crash")
    }

    @Test("branch without issue id gets the type tag only") func noIssueID() {
        // When
        let title = PullRequestTitleFormatter.format(branch: "docs/update-readme",
                                                     title: "Update README",
                                                     explicitIssueID: nil)

        // Then
        #expect(title == "[DOCS] Update README")
    }

    @Test("branch without a known type leaves the title unchanged") func unknownBranchType() {
        // When
        let title = PullRequestTitleFormatter.format(branch: "develop",
                                                     title: "Release 1.3.0",
                                                     explicitIssueID: nil)

        // Then
        #expect(title == "Release 1.3.0")
    }
}
