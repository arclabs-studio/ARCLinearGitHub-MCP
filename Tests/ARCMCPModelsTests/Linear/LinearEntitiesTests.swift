//
//  LinearEntitiesTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPModels

// MARK: - LinearEntitiesTests

@Suite(.tags(.unit))
struct LinearEntitiesTests {
    // MARK: Priority

    @Test("Priority — raw values mirror Linear API") func priorityRawValues() {
        #expect(Priority.noPriority.rawValue == 0)
        #expect(Priority.urgent.rawValue == 1)
        #expect(Priority.high.rawValue == 2)
        #expect(Priority.normal.rawValue == 3)
        #expect(Priority.low.rawValue == 4)
    }

    @Test("Priority — labels match canonical wording") func priorityLabels() {
        #expect(Priority.noPriority.label == "No priority")
        #expect(Priority.urgent.label == "Urgent")
        #expect(Priority.high.label == "High")
        #expect(Priority.normal.label == "Normal")
        #expect(Priority.low.label == "Low")
    }

    @Test("Priority — Codable round-trip") func priorityRoundTrip() throws {
        try roundTrip(Priority.urgent)
    }

    // MARK: Simple value types

    @Test("IssueState — round-trip preserves every field") func issueStateRoundTrip() throws {
        let sut = IssueState(id: "s1", name: "In Progress", type: "started", color: "#00f")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("LinearUser — round-trip preserves every field") func linearUserRoundTrip() throws {
        let sut = LinearUser(id: "u1", name: "Ada", email: "ada@example.com", displayName: "ada")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("Label — round-trip preserves every field") func labelRoundTrip() throws {
        let sut = Label(id: "l1", name: "Bug", color: "#f00")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("LinearProject — round-trip preserves every field") func linearProjectRoundTrip() throws {
        let sut = LinearProject(id: "p1", name: "Migration", key: "MIG", description: "Swift port")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("Team — round-trip preserves every field") func teamRoundTrip() throws {
        let sut = Team(id: "t1", name: "Platform", key: "PLAT")
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("WorkflowState — round-trip preserves nested team") func workflowStateRoundTrip() throws {
        let sut = WorkflowState(id: "ws1",
                                name: "Backlog",
                                type: "unstarted",
                                color: "#888",
                                team: Team(id: "t1", name: "Platform", key: "PLAT"))
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    // MARK: Issue

    @Test("Issue — defaults and round-trip preserve nested entities") func issueRoundTrip() throws {
        let sut = Issue(id: "i1",
                        identifier: "PLAT-7",
                        title: "Migrate to Swift",
                        description: "Replace Python MCP server",
                        priority: .high,
                        priorityLabel: "High",
                        state: IssueState(id: "s1", name: "In Progress"),
                        assignee: LinearUser(id: "u1", name: "Ada"),
                        creator: LinearUser(id: "u2", name: "Hopper"),
                        labels: [Label(id: "l1", name: "migration")],
                        project: LinearProject(id: "p1", name: "Migration"),
                        team: Team(id: "t1", name: "Platform", key: "PLAT"),
                        url: "https://linear.app/issue/PLAT-7",
                        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                        updatedAt: Date(timeIntervalSince1970: 1_700_001_000))
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }

    @Test("Issue — default initialiser uses Priority.normal and empty labels") func issueDefaults() {
        let sut = Issue(id: "i1", identifier: "PLAT-1", title: "Stub")
        #expect(sut.priority == .normal)
        #expect(sut.labels.isEmpty)
        #expect(sut.description == nil)
    }

    // MARK: Workspace

    @Test("LinearWorkspace — round-trip preserves teams and viewer") func workspaceRoundTrip() throws {
        let sut = LinearWorkspace(name: "arclabs",
                                  teams: [Team(id: "t1", name: "Platform", key: "PLAT")],
                                  viewer: LinearUser(id: "u1", name: "Ada"))
        let decoded = try roundTrip(sut)
        #expect(decoded == sut)
    }
}

// MARK: - Helpers

private extension LinearEntitiesTests {
    @discardableResult func roundTrip<T: Codable & Equatable>(_ value: T) throws -> T {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}
