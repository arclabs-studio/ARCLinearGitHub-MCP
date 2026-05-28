//
//  LinearToolDefinitions.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - LinearToolDefinitions

enum LinearToolDefinitions {
    static let all: [Tool] = [listIssues,
                              getIssue,
                              createIssue,
                              updateIssue,
                              listStates,
                              listLabels,
                              listWorkspaces,
                              createComment,
                              listComments]

    static let listIssues: Tool = .init(name: "linear_list_issues",
                                        description: "List issues from a Linear project.",
                                        inputSchema: JSONSchema
                                            .object(properties: ["project": JSONSchema
                                                    .string(description: "Project/team key (e.g. PROJ)"),
                                                "state": JSONSchema
                                                    .string(description: "Optional state filter (e.g. 'In Progress')"),
                                                "limit": JSONSchema
                                                    .integer(description: "Max issues returned",
                                                             minimum: 1,
                                                             maximum: 250)]))

    static let getIssue: Tool = .init(name: "linear_get_issue",
                                      description: "Get details for a Linear issue by identifier (e.g. PROJ-123).",
                                      inputSchema: JSONSchema
                                          .object(properties: ["issue_id": JSONSchema
                                                      .string(description: "Issue identifier such as PROJ-123")],
                                          required: ["issue_id"]))

    static let createIssue: Tool = .init(name: "linear_create_issue",
                                         description: "Create a new issue in Linear.",
                                         inputSchema: JSONSchema
                                             .object(properties: ["title": JSONSchema
                                                         .string(description: "Issue title"),
                                                 "description": JSONSchema
                                                     .string(description: "Optional Markdown description"),
                                                 "project": JSONSchema
                                                     .string(description: "Project/team key"),
                                                 "priority": JSONSchema
                                                     .integer(description: "1=Urgent 2=High 3=Normal 4=Low",
                                                              minimum: 0,
                                                              maximum: 4),
                                                 "labels": JSONSchema
                                                     .array(items: JSONSchema.string(),
                                                            description: "Optional list of label names to apply")],
                                             required: ["title"]))

    static let updateIssue: Tool = .init(name: "linear_update_issue",
                                         description: "Update an existing Linear issue.",
                                         inputSchema: JSONSchema
                                             .object(properties: ["issue_id": JSONSchema
                                                         .string(description: "Issue identifier such as PROJ-123"),
                                                 "state": JSONSchema
                                                     .string(description: "New workflow state name"),
                                                 "assignee": JSONSchema
                                                     .string(description: "Assignee name or email"),
                                                 "title": JSONSchema
                                                     .string(description: "New title"),
                                                 "description": JSONSchema
                                                     .string(description: "New Markdown body (full replacement)"),
                                                 "priority": JSONSchema
                                                     .integer(description: "1=Urgent 2=High 3=Normal 4=Low",
                                                              minimum: 0,
                                                              maximum: 4)],
                                             required: ["issue_id"]))

    static let listStates: Tool = .init(name: "linear_list_states",
                                        description: "List available workflow states for a Linear team.",
                                        inputSchema: JSONSchema
                                            .object(properties: ["project": JSONSchema
                                                    .string(description: "Project/team key")]))

    static let listLabels: Tool = .init(name: "linear_list_labels",
                                        description: "List available labels for a Linear team.",
                                        inputSchema: JSONSchema
                                            .object(properties: ["project": JSONSchema
                                                    .string(description: "Project/team key")]))

    static let listWorkspaces: Tool = .init(name: "linear_list_workspaces",
                                            description: "List all configured Linear workspaces and their teams.",
                                            inputSchema: JSONSchema.object(properties: [:]))

    static let createComment: Tool = .init(name: "linear_create_comment",
                                           description: "Post a Markdown comment on a Linear issue.",
                                           inputSchema: JSONSchema
                                               .object(properties: ["issue_id": JSONSchema
                                                           .string(description: "Issue identifier such as PROJ-123"),
                                                   "body": JSONSchema
                                                       .string(description: "Markdown comment body")],
                                               required: ["issue_id", "body"]))

    static let listComments: Tool = .init(name: "linear_list_comments",
                                          description: "List comments on a Linear issue (most recent first).",
                                          inputSchema: JSONSchema
                                              .object(properties: ["issue_id": JSONSchema
                                                          .string(description: "Issue identifier such as PROJ-123"),
                                                  "limit": JSONSchema
                                                      .integer(description: "Max comments returned",
                                                               minimum: 1,
                                                               maximum: 100)],
                                              required: ["issue_id"]))
}
