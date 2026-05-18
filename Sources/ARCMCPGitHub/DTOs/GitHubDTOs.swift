//
//  GitHubDTOs.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - Repository

struct RepositoryDTO: Decodable {
    let id: Int
    let name: String
    let fullName: String
    let description: String?
    let htmlURL: String
    let defaultBranch: String
    let isPrivate: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case fullName = "full_name"
        case description
        case htmlURL = "html_url"
        case defaultBranch = "default_branch"
        case isPrivate = "private"
    }
}

// MARK: - Branch

struct BranchDTO: Decodable {
    let name: String
    let commit: CommitRef?
    let isProtected: Bool?

    struct CommitRef: Decodable {
        let sha: String
        let url: String?
    }

    enum CodingKeys: String, CodingKey {
        case name
        case commit
        case isProtected = "protected"
    }
}

// MARK: - Git reference

struct GitRefDTO: Decodable {
    let ref: String
    let object: RefObject?
    let url: String?

    struct RefObject: Decodable {
        let sha: String
    }
}

// MARK: - Pull request

struct PullRequestDTO: Decodable {
    let id: Int
    let number: Int
    let title: String
    let body: String?
    let state: String
    let htmlURL: String
    let head: BranchRefDTO
    let base: BranchRefDTO
    let user: GitHubUserDTO?
    let isDraft: Bool?
    let isMerged: Bool?
    let mergeable: Bool?
    let createdAt: Date?
    let updatedAt: Date?
    let mergedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, number, title, body, state, head, base, user, mergeable
        case htmlURL = "html_url"
        case isDraft = "draft"
        case isMerged = "merged"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case mergedAt = "merged_at"
    }
}

struct BranchRefDTO: Decodable {
    let ref: String
    let sha: String
    let repo: RepoStub?

    struct RepoStub: Decodable {
        let htmlURL: String?

        enum CodingKeys: String, CodingKey {
            case htmlURL = "html_url"
        }
    }
}

struct GitHubUserDTO: Decodable {
    let login: String
    let id: Int
    let avatarURL: String?
    let htmlURL: String?

    enum CodingKeys: String, CodingKey {
        case login, id
        case avatarURL = "avatar_url"
        case htmlURL = "html_url"
    }
}

// MARK: - Commit

struct CommitDTO: Decodable {
    let sha: String
    let commit: CommitInner
    let htmlURL: String?

    struct CommitInner: Decodable {
        let message: String
    }

    enum CodingKeys: String, CodingKey {
        case sha, commit
        case htmlURL = "html_url"
    }
}

// MARK: - Error response

struct GitHubErrorDTO: Decodable {
    let message: String
    let documentationURL: String?
    let errors: [GitHubErrorDetailDTO]?

    enum CodingKeys: String, CodingKey {
        case message, errors
        case documentationURL = "documentation_url"
    }
}

struct GitHubErrorDetailDTO: Decodable {
    let resource: String?
    let code: String?
    let field: String?
    let message: String?
}
