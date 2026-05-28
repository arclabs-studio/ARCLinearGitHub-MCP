//
//  AppDependencies+Mock.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPCore
import ARCMCPModels
import Foundation

// MARK: - Mock AppDependencies builder

public extension AppDependencies {
    /// Build a fully canned `AppDependencies` for tests. Every closure has a sensible
    /// default that returns empty data; pass `overrides` to swap individual closures
    /// for failure paths or recorded payloads.
    static func mock(defaultProject: String = "PLAT",
                     defaultRepo: String = "MyApp",
                     githubOrganisation: String = "arclabs-studio",
                     overrides: (inout AppDependencies) -> Void = { _ in }) -> AppDependencies {
        var deps = AppDependencies(listIssues: { _, _, _ in [] },
                                   getIssue: { _ in nil },
                                   createIssue: { _, title, _, priority, _ in MockEntities.issue(title: title,
                                                                                                 priority: priority) },
                                   updateIssue: { id, _, _, title, _, priority in
                                       MockEntities.issue(identifier: id,
                                                          title: title ?? "Updated",
                                                          priority: priority ?? .normal)
                                   },
                                   listStates: { _ in [] },
                                   listLabels: { _ in [] },
                                   listWorkspaces: { [] },
                                   resolveTeam: { _ in MockEntities.team },
                                   createComment: { id, body in MockEntities.comment(issueID: id, body: body) },
                                   listComments: { _, _ in [MockEntities.comment()] },
                                   listBranches: { _, _ in [] },
                                   createBranch: { _, _, _, _, _ in MockEntities.branch },
                                   getBranch: { _, _ in nil },
                                   deleteBranch: { _, _ in true },
                                   listPullRequests: { _, _, _ in [] },
                                   createPullRequest: { _, title, body, _, _, _, draft in
                                       MockEntities.pullRequest(title: title, body: body, draft: draft)
                                   },
                                   getPullRequest: { _, _ in nil },
                                   getDefaultBranch: { _ in "develop" },
                                   defaultProject: defaultProject,
                                   defaultRepo: defaultRepo,
                                   githubOrganisation: githubOrganisation)
        overrides(&deps)
        return deps
    }
}

// MARK: - Mock entities

public enum MockEntities {
    public static let team = Team(id: "t1", name: "Platform", key: "PLAT")

    public static let branch = Branch(name: "feature/PLAT-1-test", sha: "sha", isProtected: false)

    public static func issue(identifier: String = "PLAT-1",
                             title: String = "Mock issue",
                             priority: Priority = .normal) -> Issue {
        Issue(id: "id-\(identifier)",
              identifier: identifier,
              title: title,
              priority: priority,
              priorityLabel: priority.label,
              team: team,
              url: "https://linear.app/issue/\(identifier)")
    }

    public static func comment(issueID: String = "PLAT-1",
                               body: String = "Mock comment") -> Comment {
        Comment(id: "comment-\(issueID)",
                body: body,
                url: "https://linear.app/issue/\(issueID)#comment-1",
                createdAt: nil,
                updatedAt: nil,
                user: nil)
    }

    public static func pullRequest(title: String = "PR title",
                                   body: String? = nil,
                                   draft: Bool = false) -> PullRequest {
        PullRequest(id: 1,
                    number: 42,
                    title: title,
                    body: body,
                    state: "open",
                    htmlURL: "https://github.com/x/y/pull/42",
                    head: BranchRef(ref: "feature/PLAT-1-test", sha: "h"),
                    base: BranchRef(ref: "develop", sha: "b"),
                    user: GitHubUser(login: "ada", id: 1),
                    isDraft: draft)
    }
}
