//
//  AppDependencies+Production.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPGitHub
import ARCMCPLinear
import ARCMCPModels
import ARCMCPNetworking
import Foundation

// MARK: - Production wiring

public extension AppDependencies {
    // Wires the real Linear `WorkspaceRegistry` and GitHub client against
    // supplied `Settings`. The single `HTTPClient` is shared between layers so
    // retry behaviour, timeouts and instrumentation stay consistent.
    // swiftlint:disable function_body_length
    static func production(settings: Settings, http: HTTPClient = HTTPClient()) -> AppDependencies {
        let registry = WorkspaceRegistry(apiKeys: settings.resolvedWorkspaces,
                                         endpoint: settings.linearEndpoint,
                                         httpFactory: { http })
        let github = GitHubAPIClient(token: settings.githubToken,
                                     organisation: settings.githubOrganisation,
                                     baseURL: settings.githubBaseURL,
                                     http: http)
        let defaultProject = settings.defaultProject
        let defaultRepo = settings.defaultRepo
        return AppDependencies(listIssues: { project, state, limit in
                                   let key = project ?? defaultProject
                                   let client = try await registry.resolveClient(forTeamKey: key)
                                   return try await client.listIssues(teamKey: key, state: state, first: limit)
                               },
                               getIssue: { identifier in
                                   let client = try await registry.resolveClient(forIssue: identifier)
                                   return try await client.searchIssue(identifier: identifier)
                               },
                               createIssue: { project, title, description, priority, labels in
                                   let key = project ?? defaultProject
                                   let client = try await registry.resolveClient(forTeamKey: key)
                                   guard let team = try await client.getTeam(byKey: key) else {
                                       throw MCPDomainError.teamNotFound(key)
                                   }
                                   let allLabels = labels.isEmpty
                                       ? []
                                       : try await client.listLabels(teamID: team.id)
                                   let labelIDs = resolveLabelIDs(names: labels, available: allLabels)
                                   let request = CreateIssueRequest(title: title,
                                                                    teamID: team.id,
                                                                    description: description,
                                                                    priority: priority,
                                                                    labelIDs: labelIDs)
                                   return try await client.createIssue(request)
                               },
                               updateIssue: { identifier, stateName, assigneeName, title, description, priority in
                                   let client = try await registry.resolveClient(forIssue: identifier)
                                   guard let issue = try await client.searchIssue(identifier: identifier) else {
                                       throw MCPDomainError.issueNotFound(identifier)
                                   }
                                   let stateID = try await resolveStateID(client: client, issue: issue, name: stateName)
                                   let assigneeID = try await resolveAssigneeID(client: client, name: assigneeName)
                                   let request = UpdateIssueRequest(title: title,
                                                                    description: description,
                                                                    priority: priority,
                                                                    stateID: stateID,
                                                                    assigneeID: assigneeID)
                                   return try await client.updateIssue(id: issue.id, request: request)
                               },
                               listStates: { project in
                                   let key = project ?? defaultProject
                                   let client = try await registry.resolveClient(forTeamKey: key)
                                   guard let team = try await client.getTeam(byKey: key) else {
                                       throw MCPDomainError.teamNotFound(key)
                                   }
                                   return try await client.listWorkflowStates(teamID: team.id)
                               },
                               listLabels: { project in
                                   let key = project ?? defaultProject
                                   let client = try await registry.resolveClient(forTeamKey: key)
                                   guard let team = try await client.getTeam(byKey: key) else {
                                       throw MCPDomainError.teamNotFound(key)
                                   }
                                   return try await client.listLabels(teamID: team.id)
                               },
                               listWorkspaces: {
                                   await registry.listAllWorkspacesWithTeams()
                               },
                               resolveTeam: { project in
                                   let key = project ?? defaultProject
                                   let client = try await registry.resolveClient(forTeamKey: key)
                                   guard let team = try await client.getTeam(byKey: key) else {
                                       throw MCPDomainError.teamNotFound(key)
                                   }
                                   return team
                               },
                               createComment: { identifier, body in
                                   let client = try await registry.resolveClient(forIssue: identifier)
                                   guard let issue = try await client.searchIssue(identifier: identifier) else {
                                       throw MCPDomainError.issueNotFound(identifier)
                                   }
                                   return try await client.createComment(issueID: issue.id, body: body)
                               },
                               listComments: { identifier, limit in
                                   let client = try await registry.resolveClient(forIssue: identifier)
                                   guard let issue = try await client.searchIssue(identifier: identifier) else {
                                       throw MCPDomainError.issueNotFound(identifier)
                                   }
                                   return try await client.listComments(issueID: issue.id, first: limit)
                               },
                               listBranches: { repo, limit in
                                   try await github.listBranches(repo: repo ?? defaultRepo, perPage: limit)
                               },
                               createBranch: { _, _, _, _, baseBranch in
                                   // Branch name composition happens in the tool handler — this closure
                                   // only forwards the resolved name. See createBranchAlias below.
                                   _ = baseBranch
                                   throw MCPDomainError
                                       .invalidInput("createBranch must be invoked via the tool handler")
                                       as Error
                               },
                               getBranch: { repo, name in
                                   try await github.getBranch(repo: repo ?? defaultRepo, name: name)
                               },
                               deleteBranch: { repo, name in
                                   try await github.deleteBranch(repo: repo ?? defaultRepo, branchName: name)
                               },
                               listPullRequests: { repo, state, limit in
                                   try await github.listPullRequests(repo: repo ?? defaultRepo, state: state,
                                                                     perPage: limit)
                               },
                               createPullRequest: { branch, title, body, _, repo, baseBranch, draft in
                                   try await github.createPullRequest(repo: repo ?? defaultRepo,
                                                                      title: title,
                                                                      head: branch,
                                                                      base: baseBranch,
                                                                      body: body,
                                                                      draft: draft)
                               },
                               getPullRequest: { number, repo in
                                   try await github.getPullRequest(repo: repo ?? defaultRepo, number: number)
                               },
                               getDefaultBranch: { repo in
                                   try await github.getDefaultBranch(repo: repo ?? defaultRepo)
                               },
                               defaultProject: defaultProject,
                               defaultRepo: defaultRepo,
                               githubOrganisation: settings.githubOrganisation)
            .overridingCreateBranch(github: github, defaultRepo: defaultRepo)
    }

    // swiftlint:enable function_body_length

    /// Replaces the default `createBranch` closure with one that composes the branch name
    /// from `branchType`/`description`/`issueID` via the validators package.
    func overridingCreateBranch(github: GitHubAPIClient, defaultRepo: String) -> AppDependencies {
        var copy = self
        copy.createBranch = { branchType, description, issueID, repo, baseBranch in
            let name = try BranchNameComposer.compose(type: branchType, description: description, issueID: issueID)
            return try await github.createBranch(repo: repo ?? defaultRepo,
                                                 branchName: name,
                                                 baseBranch: baseBranch)
        }
        return copy
    }
}

// MARK: - Helpers

private func resolveLabelIDs(names: [String], available: [Label]) -> [String] {
    guard !names.isEmpty else { return [] }
    let lookup = Dictionary(uniqueKeysWithValues: available.map { ($0.name.lowercased(), $0.id) })
    return names.compactMap { lookup[$0.lowercased()] }
}

private func resolveStateID(client: LinearAPIClient,
                            issue: Issue,
                            name: String?) async throws -> String? {
    guard let name, let team = issue.team else { return nil }
    guard let state = try await client.getState(teamID: team.id, name: name) else {
        throw MCPDomainError.invalidInput("State '\(name)' was not found for team '\(team.key)'")
    }
    return state.id
}

private func resolveAssigneeID(client: LinearAPIClient, name: String?) async throws -> String? {
    guard let name else { return nil }
    let target = name.lowercased()
    let users = try await client.listUsers()
    let match = users.first {
        $0.name.lowercased() == target || ($0.email?.lowercased() == target)
    }
    guard let user = match else {
        throw MCPDomainError.invalidInput("User '\(name)' was not found")
    }
    return user.id
}
