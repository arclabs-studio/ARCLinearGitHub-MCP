//
//  GitHubMapping.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation

// MARK: - DTO → entity mapping

extension RepositoryDTO {
    func toEntity() -> Repository {
        Repository(id: id,
                   name: name,
                   fullName: fullName,
                   description: description,
                   htmlURL: htmlURL,
                   defaultBranch: defaultBranch,
                   isPrivate: isPrivate)
    }
}

extension BranchDTO {
    func toEntity() -> Branch {
        Branch(name: name,
               sha: commit?.sha,
               isProtected: isProtected ?? false,
               commitURL: commit?.url)
    }
}

extension GitRefDTO {
    func toEntity() -> GitRef {
        GitRef(ref: ref, objectSHA: object?.sha ?? "", url: url)
    }
}

extension PullRequestDTO {
    func toEntity() -> PullRequest {
        PullRequest(id: id,
                    number: number,
                    title: title,
                    body: body,
                    state: state,
                    htmlURL: htmlURL,
                    head: head.toEntity(),
                    base: base.toEntity(),
                    user: user?.toEntity(),
                    isDraft: isDraft ?? false,
                    isMerged: isMerged ?? false,
                    mergeable: mergeable,
                    createdAt: createdAt,
                    updatedAt: updatedAt,
                    mergedAt: mergedAt)
    }
}

extension BranchRefDTO {
    func toEntity() -> BranchRef {
        BranchRef(ref: ref, sha: sha, url: repo?.htmlURL)
    }
}

extension GitHubUserDTO {
    func toEntity() -> GitHubUser {
        GitHubUser(login: login, id: id, avatarURL: avatarURL, htmlURL: htmlURL)
    }
}

extension CommitDTO {
    func toEntity() -> GitHubCommit {
        GitHubCommit(sha: sha,
                     message: commit.message,
                     author: nil,
                     htmlURL: htmlURL,
                     committedDate: nil)
    }
}
