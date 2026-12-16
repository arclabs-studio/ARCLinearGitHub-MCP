//
//  GitHubToolHandlers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPValidators
import Foundation
import MCP

// MARK: - GitHubToolHandlers

enum GitHubToolHandlers {
    static func handle(name: String,
                       arguments: [String: Value]?,
                       dependencies: AppDependencies) async -> CallTool.Result? {
        let args = ArgumentAccess(arguments)
        switch name {
        case "github_list_branches": return await listBranches(args, dependencies)
        case "github_create_branch": return await createBranch(args, dependencies)
        case "github_list_prs": return await listPullRequests(args, dependencies)
        case "github_create_pr": return await createPullRequest(args, dependencies)
        case "github_get_pr": return await getPullRequest(args, dependencies)
        case "github_get_default_branch": return await getDefaultBranch(args, dependencies)
        default: return nil
        }
    }
}

// MARK: - Individual handlers

private extension GitHubToolHandlers {
    static func listBranches(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let repo = args.string("repo")
            let limit = args.int("limit") ?? 100
            let branches = try await deps.listBranches(repo, limit)
            return ResponseEnvelope.success(["repository": .string(repositoryLabel(repo: repo, deps: deps)),
                                             "count": .int(branches.count),
                                             "branches": .array(branches.map { $0.toMCPValue() })])
        }
    }

    static func createBranch(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let branchType = try args.requireString("branch_type")
            let description = try args.requireString("description")
            let issueID = args.string("issue_id")
            let repo = args.string("repo")
            let baseBranch = args.string("base_branch")
            let branchName = try BranchNameComposer.compose(type: branchType,
                                                            description: description,
                                                            issueID: issueID)
            if let existing = try await deps.getBranch(repo, branchName) {
                return ResponseEnvelope.failure(error: "Branch '\(branchName)' already exists",
                                                extra: ["branch_name": .string(branchName),
                                                        "branch": existing.toMCPValue()])
            }
            let branch = try await deps.createBranch(branchType, description, issueID, repo, baseBranch)
            return ResponseEnvelope.success(["branch": branch.toMCPValue(),
                                             "branch_name": .string(branchName),
                                             "repository": .string(repositoryLabel(repo: repo, deps: deps)),
                                             "message": .string("Created branch '\(branchName)'")])
        }
    }

    static func listPullRequests(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let repo = args.string("repo")
            let state = args.pullRequestState("state", default: .open)
            let limit = args.int("limit") ?? 30
            let prs = try await deps.listPullRequests(repo, state, limit)
            return ResponseEnvelope.success(["repository": .string(repositoryLabel(repo: repo, deps: deps)),
                                             "state": .string(state.rawValue),
                                             "count": .int(prs.count),
                                             "pull_requests": .array(prs.map { $0.toMCPValue() })])
        }
    }

    static func createPullRequest(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let branch = try args.requireString("branch")
            let title = try args.requireString("title")
            let body = args.string("body")
            let issueID = args.string("issue_id")
            let repo = args.string("repo")
            let baseBranch = args.string("base_branch")
            let draft = args.bool("draft") ?? false
            let formattedTitle = PullRequestTitleFormatter.format(branch: branch,
                                                                  title: title,
                                                                  explicitIssueID: issueID)
            let composedBody = PullRequestBodyComposer.compose(body: body, issueID: issueID)
            let pullRequest = try await deps.createPullRequest(branch, formattedTitle, composedBody, issueID, repo,
                                                               baseBranch, draft)
            let message = "Created PR #\(pullRequest.number): \(pullRequest.title)"
            return ResponseEnvelope.success(["pull_request": pullRequest.toMCPValue(),
                                             "url": .string(pullRequest.htmlURL),
                                             "message": .string(message)])
        }
    }

    static func getPullRequest(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let number = try args.requireInt("pr_number")
            let repo = args.string("repo")
            guard let pr = try await deps.getPullRequest(number, repo) else {
                return ResponseEnvelope.failure(error: "PR #\(number) not found")
            }
            return ResponseEnvelope.success(["pull_request": pr.toMCPValue()])
        }
    }

    static func getDefaultBranch(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let repo = args.string("repo")
            let branch = try await deps.getDefaultBranch(repo)
            return ResponseEnvelope.success(["repository": .string(repositoryLabel(repo: repo, deps: deps)),
                                             "default_branch": .string(branch)])
        }
    }

    static func repositoryLabel(repo: String?, deps: AppDependencies) -> String {
        let name = repo ?? deps.defaultRepo
        if name.contains("/") { return name }
        return "\(deps.githubOrganisation)/\(name)"
    }
}

// MARK: - PR title + body formatting

enum PullRequestTitleFormatter {
    static func format(branch: String, title: String, explicitIssueID: String?) -> String {
        let validation = BranchValidator.validate(branch)
        guard let branchType = validation.branchType else { return title }
        let prefix = branchType.pullRequestPrefix
        if let issueID = explicitIssueID ?? validation.issueID {
            return "[\(prefix)][\(issueID)] \(title)"
        }
        return "[\(prefix)] \(title)"
    }
}

enum PullRequestBodyComposer {
    static func compose(body: String?, issueID: String?) -> String? {
        guard let issueID else { return body }
        let link = "Linear Issue: [\(issueID)](https://linear.app/issue/\(issueID))"
        guard let body, !body.isEmpty else { return link }
        return "\(body)\n\n---\n\(link)"
    }
}
