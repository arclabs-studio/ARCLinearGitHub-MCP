//
//  AppDependencies.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPGitHub
import ARCMCPLinear
import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - AppDependencies

/// Sendable bag of async closures consumed by the MCP tool handlers.
///
/// Each closure represents one capability the handler layer needs. The Majid /
/// microapps approach: tools never see concrete clients, only typed closures.
/// `production(settings:)` wires the real `LinearAPIClient` + `GitHubAPIClient`
/// actors; tests build their own `AppDependencies` with canned closures.
public struct AppDependencies: Sendable {
    // MARK: Linear

    public var listIssues: @Sendable (_ project: String?, _ state: String?, _ limit: Int) async throws -> [Issue]
    public var getIssue: @Sendable (_ identifier: String) async throws -> Issue?
    public var createIssue: @Sendable (_ project: String?, _ title: String, _ description: String?,
                                       _ priority: Priority, _ labels: [String]) async throws -> Issue
    public var updateIssue: @Sendable (_ identifier: String, _ state: String?, _ assignee: String?,
                                       _ title: String?, _ description: String?,
                                       _ priority: Priority?) async throws -> Issue
    public var listStates: @Sendable (_ project: String?) async throws -> [WorkflowState]
    public var listLabels: @Sendable (_ project: String?) async throws -> [Label]
    public var listWorkspaces: @Sendable () async throws -> [LinearWorkspace]
    public var resolveTeam: @Sendable (_ project: String?) async throws -> Team
    public var createComment: @Sendable (_ identifier: String, _ body: String) async throws -> Comment
    public var listComments: @Sendable (_ identifier: String, _ limit: Int) async throws -> [Comment]

    // MARK: GitHub

    public var listBranches: @Sendable (_ repo: String?, _ limit: Int) async throws -> [Branch]
    public var createBranch: @Sendable (_ branchType: String, _ description: String, _ issueID: String?,
                                        _ repo: String?, _ baseBranch: String?) async throws -> Branch
    public var getBranch: @Sendable (_ repo: String?, _ name: String) async throws -> Branch?
    public var deleteBranch: @Sendable (_ repo: String?, _ name: String) async throws -> Bool
    public var listPullRequests: @Sendable (_ repo: String?, _ state: PullRequestState, _ limit: Int) async throws
        -> [PullRequest]
    public var createPullRequest: @Sendable (_ branch: String, _ title: String, _ body: String?,
                                             _ issueID: String?, _ repo: String?, _ baseBranch: String?,
                                             _ draft: Bool) async throws -> PullRequest
    public var getPullRequest: @Sendable (_ number: Int, _ repo: String?) async throws -> PullRequest?
    public var getDefaultBranch: @Sendable (_ repo: String?) async throws -> String

    // MARK: Settings snapshot

    public var defaultProject: String
    public var defaultRepo: String
    public var githubOrganisation: String

    // MARK: Memberwise initializer

    public init(listIssues: @escaping @Sendable (String?, String?, Int) async throws -> [Issue],
                getIssue: @escaping @Sendable (String) async throws -> Issue?,
                createIssue: @escaping @Sendable (String?, String, String?, Priority, [String]) async throws -> Issue,
                updateIssue: @escaping @Sendable (String, String?, String?, String?, String?,
                                                  Priority?) async throws -> Issue,
                listStates: @escaping @Sendable (String?) async throws -> [WorkflowState],
                listLabels: @escaping @Sendable (String?) async throws -> [Label],
                listWorkspaces: @escaping @Sendable () async throws -> [LinearWorkspace],
                resolveTeam: @escaping @Sendable (String?) async throws -> Team,
                createComment createCommentClosure: @escaping @Sendable (String, String) async throws -> Comment,
                listComments listCommentsClosure: @escaping @Sendable (String, Int) async throws -> [Comment],
                listBranches: @escaping @Sendable (String?, Int) async throws -> [Branch],
                createBranch: @escaping @Sendable (String, String, String?, String?, String?) async throws -> Branch,
                getBranch: @escaping @Sendable (String?, String) async throws -> Branch?,
                deleteBranch: @escaping @Sendable (String?, String) async throws -> Bool,
                listPullRequests: @escaping @Sendable (String?, PullRequestState, Int) async throws -> [PullRequest],
                createPullRequest: @escaping @Sendable (String, String, String?, String?, String?, String?,
                                                        Bool) async throws
                    -> PullRequest,
                getPullRequest: @escaping @Sendable (Int, String?) async throws -> PullRequest?,
                getDefaultBranch: @escaping @Sendable (String?) async throws -> String,
                defaultProject: String,
                defaultRepo: String,
                githubOrganisation: String) {
        self.listIssues = listIssues
        self.getIssue = getIssue
        self.createIssue = createIssue
        self.updateIssue = updateIssue
        self.listStates = listStates
        self.listLabels = listLabels
        self.listWorkspaces = listWorkspaces
        self.resolveTeam = resolveTeam
        createComment = createCommentClosure
        listComments = listCommentsClosure
        self.listBranches = listBranches
        self.createBranch = createBranch
        self.getBranch = getBranch
        self.deleteBranch = deleteBranch
        self.listPullRequests = listPullRequests
        self.createPullRequest = createPullRequest
        self.getPullRequest = getPullRequest
        self.getDefaultBranch = getDefaultBranch
        self.defaultProject = defaultProject
        self.defaultRepo = defaultRepo
        self.githubOrganisation = githubOrganisation
    }
}
