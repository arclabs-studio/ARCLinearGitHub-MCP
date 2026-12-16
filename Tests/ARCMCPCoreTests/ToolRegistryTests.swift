//
//  ToolRegistryTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPMocks
import ARCMCPModels
import Foundation
import MCP
import Testing
@testable import ARCMCPCore

// MARK: - ToolRegistry inventory

@Suite(.tags(.unit, .critical))
struct ToolRegistryInventoryTests {
    @Test("exposes all 21 python-compatible tools") func twentyOneTools() {
        let names = Set(ToolRegistry.allTools.map(\.name))
        let expected: Set = ["linear_list_issues", "linear_get_issue", "linear_create_issue",
                             "linear_update_issue", "linear_list_states", "linear_list_labels",
                             "linear_list_workspaces", "linear_create_comment", "linear_list_comments",
                             "github_list_branches", "github_create_branch", "github_list_prs",
                             "github_create_pr", "github_get_pr", "github_get_default_branch",
                             "workflow_start_feature", "workflow_validate_branch_name",
                             "workflow_validate_commit_message", "workflow_generate_branch_name",
                             "workflow_generate_commit_message", "workflow_get_conventions"]
        #expect(names == expected)
        #expect(ToolRegistry.allTools.count == 21)
    }

    @Test("every tool has an object input schema") func inputSchemas() {
        for tool in ToolRegistry.allTools {
            guard case let .object(schema) = tool.inputSchema else {
                Issue.record("\(tool.name) input schema is not an object")
                continue
            }
            #expect(schema["type"] == .string("object"))
            #expect(schema["properties"] != nil)
        }
    }
}

// MARK: - Dispatch happy paths

@Suite(.tags(.unit, .critical))
struct ToolRegistryDispatchTests {
    @Test("unknown tool returns error envelope") func unknownTool() async {
        let deps = AppDependencies.mock()
        let result = await ToolRegistry.dispatch(name: "does_not_exist", arguments: nil, dependencies: deps)
        #expect(extractSuccess(result) == false)
    }

    @Test("workflow_get_conventions returns the branch and commit reference tables")
    func getConventions() async throws {
        let deps = AppDependencies.mock()
        let result = await ToolRegistry.dispatch(name: "workflow_get_conventions", arguments: nil, dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["branch_naming"] != nil)
        #expect(dict["commit_format"] != nil)
        guard case let .object(prNaming) = dict["pr_naming"] ?? .null else {
            Issue.record("pr_naming is not an object")
            return
        }
        #expect(prNaming["format"] == .string("[<TYPE>][<Issue-ID>] <Title>"))
        #expect(prNaming["examples"] == .array([.string("[FEATURE][PROJ-123] User Authentication"),
                                                .string("[BUGFIX][PROJ-456] Login Crash Fix"),
                                                .string("[HOTFIX][PROJ-789] Token Refresh Fix")]))
    }

    @Test("workflow_validate_branch_name returns is_valid + suggestions") func validateBranchName() async throws {
        let deps = AppDependencies.mock()
        let valid = await ToolRegistry.dispatch(name: "workflow_validate_branch_name",
                                                arguments: ["branch_name": .string("feature/PLAT-1-add-thing")],
                                                dependencies: deps)
        let validDict = try #require(extractDictionary(valid))
        #expect(validDict["is_valid"] == .bool(true))

        let invalid = await ToolRegistry.dispatch(name: "workflow_validate_branch_name",
                                                  arguments: ["branch_name": .string("nope")],
                                                  dependencies: deps)
        let invalidDict = try #require(extractDictionary(invalid))
        #expect(invalidDict["is_valid"] == .bool(false))
    }

    @Test("workflow_generate_branch_name composes a normalised name") func generateBranchName() async throws {
        let deps = AppDependencies.mock()
        let result = await ToolRegistry.dispatch(name: "workflow_generate_branch_name",
                                                 arguments: ["branch_type": .string("feature"),
                                                             "description": .string("Add User Auth"),
                                                             "issue_id": .string("PLAT-7")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["branch_name"] == .string("feature/PLAT-7-add-user-auth"))
    }

    @Test("linear_list_issues forwards arguments and maps results") func listIssues() async throws {
        let deps = AppDependencies.mock { deps in
            deps.listIssues = { _, _, _ in [MockEntities.issue(identifier: "PLAT-7")] }
        }
        let result = await ToolRegistry.dispatch(name: "linear_list_issues",
                                                 arguments: ["project": .string("PLAT")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["count"] == .int(1))
    }

    @Test("linear_update_issue forwards description to dependency") func updateIssueDescription() async throws {
        let recorded = TestRecorder<String>()
        let deps = AppDependencies.mock { deps in
            deps.updateIssue = { id, _, _, _, description, _ in
                if let description { await recorded.set(description) }
                return MockEntities.issue(identifier: id, title: "Updated")
            }
        }
        let result = await ToolRegistry.dispatch(name: "linear_update_issue",
                                                 arguments: ["issue_id": .string("PLAT-7"),
                                                             "description": .string("New body")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["success"] == .bool(true))
        #expect(await recorded.value == "New body")
    }

    @Test("linear_create_comment posts via dependency") func createComment() async throws {
        let recorded = TestRecorder<CommentInputs>()
        let deps = AppDependencies.mock { deps in
            deps.createComment = { id, body in
                await recorded.set(CommentInputs(identifier: id, body: body))
                return MockEntities.comment(issueID: id, body: body)
            }
        }
        let result = await ToolRegistry.dispatch(name: "linear_create_comment",
                                                 arguments: ["issue_id": .string("PLAT-7"),
                                                             "body": .string("LGTM 🎉")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["success"] == .bool(true))
        #expect(dict["comment"] != nil)
        let captured = try #require(await recorded.value)
        #expect(captured.identifier == "PLAT-7")
        #expect(captured.body == "LGTM 🎉")
    }

    @Test("linear_list_comments returns count + comments") func listComments() async throws {
        let deps = AppDependencies.mock { deps in
            deps.listComments = { _, _ in
                [MockEntities.comment(issueID: "PLAT-7", body: "one"),
                 MockEntities.comment(issueID: "PLAT-7", body: "two")]
            }
        }
        let result = await ToolRegistry.dispatch(name: "linear_list_comments",
                                                 arguments: ["issue_id": .string("PLAT-7")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["count"] == .int(2))
        guard case let .array(comments) = dict["comments"] ?? .null else {
            Issue.record("missing comments array"); return
        }
        #expect(comments.count == 2)
    }

    @Test("github_create_branch fails when branch already exists") func branchExists() async throws {
        let deps = AppDependencies.mock { deps in
            deps.getBranch = { _, _ in MockEntities.branch }
        }
        let result = await ToolRegistry.dispatch(name: "github_create_branch",
                                                 arguments: ["branch_type": .string("feature"),
                                                             "description": .string("test"),
                                                             "issue_id": .string("PLAT-1")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["success"] == .bool(false))
    }

    @Test("workflow_start_feature returns issue + branch + next_steps") func startFeature() async throws {
        let deps = AppDependencies.mock { deps in
            deps.createIssue = { _, title, _, priority, _ in
                MockEntities.issue(identifier: "PLAT-9", title: title, priority: priority)
            }
            deps.getBranch = { _, _ in nil }
            deps.createBranch = { _, _, _, _, _ in
                Branch(name: "feature/PLAT-9-do-it", sha: "sha", isProtected: false)
            }
        }
        let result = await ToolRegistry.dispatch(name: "workflow_start_feature",
                                                 arguments: ["title": .string("Do it")],
                                                 dependencies: deps)
        let dict = try #require(extractDictionary(result))
        #expect(dict["success"] == .bool(true))
        #expect(dict["branch_name"] == .string("feature/PLAT-9-do-it"))
        guard case let .array(steps) = dict["next_steps"] ?? .null else {
            Issue.record("missing next_steps"); return
        }
        #expect(steps.count >= 2)
    }
}

// MARK: - Helpers

private func extractDictionary(_ result: CallTool.Result) -> [String: Value]? {
    guard case let .object(dict) = result.structuredContent ?? .null else { return nil }
    return dict
}

private func extractSuccess(_ result: CallTool.Result) -> Bool? {
    guard case let .bool(value) = extractDictionary(result)?["success"] ?? .null else { return nil }
    return value
}

private actor TestRecorder<Captured: Sendable> {
    private(set) var value: Captured?

    func set(_ newValue: Captured) {
        value = newValue
    }
}

private struct CommentInputs {
    let identifier: String
    let body: String
}
