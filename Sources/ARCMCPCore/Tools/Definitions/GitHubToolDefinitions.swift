//
//  GitHubToolDefinitions.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import MCP

// MARK: - GitHubToolDefinitions

enum GitHubToolDefinitions {
    static let all: [Tool] = [listBranches,
                              createBranch,
                              listPullRequests,
                              createPullRequest,
                              getPullRequest,
                              getDefaultBranch]

    static let listBranches: Tool = .init(name: "github_list_branches",
                                          description: "List branches in a GitHub repository.",
                                          inputSchema: JSONSchema
                                              .object(properties: ["repo": JSONSchema
                                                      .string(description: "Repository name"),
                                                  "limit": JSONSchema
                                                      .integer(description: "Max branches",
                                                               minimum: 1,
                                                               maximum: 1000)]))

    static let createBranch: Tool = .init(name: "github_create_branch",
                                          description: "Create a branch following ARC naming conventions.",
                                          inputSchema: JSONSchema
                                              .object(properties: ["branch_type": JSONSchema
                                                          .string(description: "feature, bugfix, hotfix, docs, spike or release",
                                                                  enum: ["feature",
                                                                         "bugfix",
                                                                         "hotfix",
                                                                         "docs",
                                                                         "spike",
                                                                         "release"]),
                                                  "description": JSONSchema
                                                      .string(description: "Short description"),
                                                  "issue_id": JSONSchema
                                                      .string(description: "Optional Linear issue ID"),
                                                  "repo": JSONSchema
                                                      .string(description: "Repository name"),
                                                  "base_branch": JSONSchema
                                                      .string(description: "Base branch (defaults to repo default)")],
                                              required: ["branch_type", "description"]))

    static let listPullRequests: Tool = .init(name: "github_list_prs",
                                              description: "List pull requests in a repository.",
                                              inputSchema: JSONSchema
                                                  .object(properties: ["repo": JSONSchema
                                                          .string(description: "Repository name"),
                                                      "state": JSONSchema
                                                          .string(description: "PR state filter",
                                                                  enum: ["open",
                                                                         "closed",
                                                                         "all"]),
                                                      "limit": JSONSchema
                                                          .integer(description: "Max pull requests",
                                                                   minimum: 1,
                                                                   maximum: 250)]))

    static let createPullRequest: Tool = .init(name: "github_create_pr",
                                               description: "Create a pull request, formatting the title with the ARC PR prefix.",
                                               inputSchema: JSONSchema
                                                   .object(properties: ["branch": JSONSchema
                                                               .string(description: "Head branch name"),
                                                       "title": JSONSchema
                                                           .string(description: "PR title"),
                                                       "body": JSONSchema
                                                           .string(description: "Optional PR body"),
                                                       "issue_id": JSONSchema
                                                           .string(description: "Linear issue ID to link"),
                                                       "repo": JSONSchema
                                                           .string(description: "Repository name"),
                                                       "base_branch": JSONSchema
                                                           .string(description: "Base branch"),
                                                       "draft": JSONSchema
                                                           .boolean(description: "Create as draft")],
                                                   required: ["branch", "title"]))

    static let getPullRequest: Tool = .init(name: "github_get_pr",
                                            description: "Get details of a specific pull request.",
                                            inputSchema: JSONSchema
                                                .object(properties: ["pr_number": JSONSchema
                                                            .integer(description: "Pull request number",
                                                                     minimum: 1),
                                                    "repo": JSONSchema
                                                        .string(description: "Repository name")],
                                                required: ["pr_number"]))

    static let getDefaultBranch: Tool = .init(name: "github_get_default_branch",
                                              description: "Get the default branch for a repository.",
                                              inputSchema: JSONSchema
                                                  .object(properties: ["repo": JSONSchema
                                                          .string(description: "Repository name")]))
}
