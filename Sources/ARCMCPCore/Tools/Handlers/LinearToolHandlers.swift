//
//  LinearToolHandlers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation
import MCP

// MARK: - LinearToolHandlers

enum LinearToolHandlers {
    static func handle(name: String,
                       arguments: [String: Value]?,
                       dependencies: AppDependencies) async -> CallTool.Result? {
        let args = ArgumentAccess(arguments)
        switch name {
        case "linear_list_issues": return await listIssues(args, dependencies)
        case "linear_get_issue": return await getIssue(args, dependencies)
        case "linear_create_issue": return await createIssue(args, dependencies)
        case "linear_update_issue": return await updateIssue(args, dependencies)
        case "linear_list_states": return await listStates(args, dependencies)
        case "linear_list_labels": return await listLabels(args, dependencies)
        case "linear_list_workspaces": return await listWorkspaces(args, dependencies)
        case "linear_create_comment": return await createComment(args, dependencies)
        case "linear_list_comments": return await listComments(args, dependencies)
        default: return nil
        }
    }
}

// MARK: - Individual handlers

private extension LinearToolHandlers {
    static func listIssues(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let project = args.string("project")
            let state = args.string("state")
            let limit = args.int("limit") ?? 50
            let issues = try await deps.listIssues(project, state, limit)
            return ResponseEnvelope.success(["count": .int(issues.count),
                                             "issues": .array(issues.map { $0.toMCPValue() })])
        }
    }

    static func getIssue(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let identifier = try args.requireString("issue_id")
            guard let issue = try await deps.getIssue(identifier) else {
                return ResponseEnvelope.failure(error: "Issue '\(identifier)' not found")
            }
            return ResponseEnvelope.success(["issue": issue.toMCPValue()])
        }
    }

    static func createIssue(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let title = try args.requireString("title")
            let description = args.string("description")
            let project = args.string("project")
            let priority = args.priority("priority") ?? .normal
            let labels = args.strings("labels") ?? []
            let issue = try await deps.createIssue(project, title, description, priority, labels)
            return ResponseEnvelope.success(["issue": issue.toMCPValue(),
                                             "message": .string("Created issue \(issue.identifier): \(issue.title)")])
        }
    }

    static func updateIssue(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let identifier = try args.requireString("issue_id")
            let state = args.string("state")
            let assignee = args.string("assignee")
            let title = args.string("title")
            let description = args.string("description")
            let priority = args.priority("priority")
            guard state != nil || assignee != nil || title != nil || description != nil || priority != nil else {
                return ResponseEnvelope.failure(error: "No updates provided")
            }
            let issue = try await deps.updateIssue(identifier, state, assignee, title, description, priority)
            return ResponseEnvelope.success(["issue": issue.toMCPValue(),
                                             "message": .string("Updated issue \(issue.identifier)")])
        }
    }

    static func createComment(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let identifier = try args.requireString("issue_id")
            let body = try args.requireString("body")
            let comment = try await deps.createComment(identifier, body)
            return ResponseEnvelope.success(["comment": comment.toMCPValue(),
                                             "message": .string("Posted comment on \(identifier)")])
        }
    }

    static func listComments(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let identifier = try args.requireString("issue_id")
            let limit = args.int("limit") ?? 50
            let comments = try await deps.listComments(identifier, limit)
            return ResponseEnvelope.success(["count": .int(comments.count),
                                             "comments": .array(comments.map { $0.toMCPValue() })])
        }
    }

    static func listStates(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let states = try await deps.listStates(args.string("project"))
            return ResponseEnvelope.success(["states": .array(states.map { $0.toMCPValue() })])
        }
    }

    static func listLabels(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let labels = try await deps.listLabels(args.string("project"))
            return ResponseEnvelope.success(["labels": .array(labels.map { $0.toMCPValue() })])
        }
    }

    static func listWorkspaces(_: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let workspaces = try await deps.listWorkspaces()
            return ResponseEnvelope.success(["workspaces": .array(workspaces.map { $0.toMCPValue() })])
        }
    }
}

// MARK: - Shared error handling

@Sendable func safely(_ body: () async throws -> Value) async -> CallTool.Result {
    do {
        let value = try await body()
        return ResponseEnvelope.callToolResult(value)
    } catch let error as MCPDomainError {
        return ResponseEnvelope.errorResult(error.message)
    } catch let error as LinearError {
        return ResponseEnvelope.errorResult("Linear error: \(error.message)")
    } catch let error as GitHubError {
        return ResponseEnvelope.errorResult("GitHub error: \(error.message)")
    } catch {
        return ResponseEnvelope.errorResult(String(describing: error))
    }
}
