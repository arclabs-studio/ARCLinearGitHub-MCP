//
//  WorkflowToolDefinitions.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - WorkflowToolDefinitions

enum WorkflowToolDefinitions {
    static let all: [Tool] = [startFeature,
                              validateBranchName,
                              validateCommitMessage,
                              generateBranchName,
                              generateCommitMessage,
                              getConventions]

    static let startFeature: Tool = .init(name: "workflow_start_feature",
                                          description: "Create a Linear issue and matching GitHub branch in one step.",
                                          inputSchema: JSONSchema
                                              .object(properties: ["title": JSONSchema
                                                          .string(description: "Feature title"),
                                                  "description": JSONSchema
                                                      .string(description: "Optional Linear description"),
                                                  "repo": JSONSchema
                                                      .string(description: "GitHub repository"),
                                                  "project": JSONSchema
                                                      .string(description: "Linear project/team key"),
                                                  "priority": JSONSchema
                                                      .integer(description: "1=Urgent 2=High 3=Normal 4=Low",
                                                               minimum: 0,
                                                               maximum: 4),
                                                  "branch_type": JSONSchema
                                                      .string(description: "Branch prefix",
                                                              enum: ["feature",
                                                                     "bugfix",
                                                                     "hotfix",
                                                                     "docs",
                                                                     "spike",
                                                                     "release"])],
                                              required: ["title"]))

    static let validateBranchName: Tool = .init(name: "workflow_validate_branch_name",
                                                description: "Validate a branch name against ARC naming conventions.",
                                                inputSchema: JSONSchema
                                                    .object(properties: ["branch_name": JSONSchema
                                                                .string(description: "Branch name to validate")],
                                                    required: ["branch_name"]))

    static let validateCommitMessage: Tool = .init(name: "workflow_validate_commit_message",
                                                   description: "Validate a commit message against the Conventional Commits format.",
                                                   inputSchema: JSONSchema
                                                       .object(properties: ["message": JSONSchema
                                                                   .string(description: "Commit message to validate")],
                                                       required: ["message"]))

    static let generateBranchName: Tool = .init(name: "workflow_generate_branch_name",
                                                description: "Generate a valid branch name from a type, description and optional issue ID.",
                                                inputSchema: JSONSchema
                                                    .object(properties: ["branch_type": JSONSchema
                                                                .string(description: "Branch prefix",
                                                                        enum: ["feature",
                                                                               "bugfix",
                                                                               "hotfix",
                                                                               "docs",
                                                                               "spike",
                                                                               "release"]),
                                                        "description": JSONSchema
                                                            .string(description: "Short description"),
                                                        "issue_id": JSONSchema
                                                            .string(description: "Optional Linear issue ID")],
                                                    required: ["branch_type",
                                                               "description"]))

    static let generateCommitMessage: Tool = .init(name: "workflow_generate_commit_message",
                                                   description: "Generate a valid Conventional Commit message.",
                                                   inputSchema: JSONSchema
                                                       .object(properties: ["commit_type": JSONSchema
                                                                   .string(description: "Commit type",
                                                                           enum: ["feat",
                                                                                  "fix",
                                                                                  "docs",
                                                                                  "style",
                                                                                  "refactor",
                                                                                  "perf",
                                                                                  "test",
                                                                                  "chore",
                                                                                  "build",
                                                                                  "ci",
                                                                                  "revert"]),
                                                           "subject": JSONSchema
                                                               .string(description: "Commit subject"),
                                                           "scope": JSONSchema
                                                               .string(description: "Optional scope")],
                                                       required: ["commit_type", "subject"]))

    static let getConventions: Tool = .init(name: "workflow_get_conventions",
                                            description: "Return the full reference of branch / commit / PR naming conventions.",
                                            inputSchema: JSONSchema.object(properties: [:]))
}
