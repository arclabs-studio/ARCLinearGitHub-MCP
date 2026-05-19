//
//  NamingStandardsTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPValidators

// MARK: - NamingStandardsTests

@Suite(.tags(.unit))
struct NamingStandardsTests {
    @Test("reserved branch names cover the canonical four") func reservedNames() {
        #expect(NamingStandards.reservedBranchNames == ["main", "master", "develop", "HEAD"])
    }

    @Test("max commit subject length is 100 chars") func maxCommitLength() {
        #expect(NamingStandards.maxCommitSubjectLength == 100)
    }

    @Test("priority levels map to canonical labels") func priorityLevels() {
        #expect(NamingStandards.linearPriorityLevels[0] == "No priority")
        #expect(NamingStandards.linearPriorityLevels[1] == "Urgent")
        #expect(NamingStandards.linearPriorityLevels[2] == "High")
        #expect(NamingStandards.linearPriorityLevels[3] == "Normal")
        #expect(NamingStandards.linearPriorityLevels[4] == "Low")
    }

    @Test("default linear states cover backlog → canceled") func defaultStates() {
        #expect(NamingStandards.linearDefaultStates == ["Backlog", "Todo", "In Progress", "In Review", "Done",
                                                        "Canceled"])
    }
}
