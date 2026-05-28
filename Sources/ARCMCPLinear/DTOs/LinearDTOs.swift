//
//  LinearDTOs.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GraphQL envelope

struct GraphQLEnvelope<Payload: Decodable & Sendable>: Decodable {
    let data: Payload?
    let errors: [GraphQLErrorPayload]?
}

struct GraphQLErrorPayload: Decodable {
    let message: String
}

// MARK: - Linear DTOs

struct LinearViewerData: Decodable {
    let viewer: LinearUserDTO
}

struct LinearTeamsData: Decodable {
    let teams: TeamConnection

    struct TeamConnection: Decodable {
        let nodes: [TeamDTO]
    }
}

struct LinearWorkflowStatesData: Decodable {
    let workflowStates: WorkflowStateConnection

    struct WorkflowStateConnection: Decodable {
        let nodes: [WorkflowStateDTO]
    }
}

struct LinearIssuesData: Decodable {
    let issues: IssueConnection

    struct IssueConnection: Decodable {
        let nodes: [IssueDTO]
    }
}

struct LinearIssueByIDData: Decodable {
    let issue: IssueDTO?
}

struct LinearIssueCreateData: Decodable {
    let issueCreate: IssueMutationPayload
}

struct LinearIssueUpdateData: Decodable {
    let issueUpdate: IssueMutationPayload
}

struct IssueMutationPayload: Decodable {
    let success: Bool
    let issue: IssueDTO?
}

struct LinearLabelsData: Decodable {
    let issueLabels: LabelConnection

    struct LabelConnection: Decodable {
        let nodes: [LabelDTO]
    }
}

struct LinearUsersData: Decodable {
    let users: UserConnection

    struct UserConnection: Decodable {
        let nodes: [LinearUserDTO]
    }
}

// MARK: - Atom DTOs

struct LinearUserDTO: Decodable {
    let id: String
    let name: String
    let email: String?
    let displayName: String?
}

struct TeamDTO: Decodable {
    let id: String
    let name: String
    let key: String
}

struct LabelDTO: Decodable {
    let id: String
    let name: String
    let color: String?
}

struct IssueStateDTO: Decodable {
    let id: String
    let name: String
    let type: String?
    let color: String?
}

struct WorkflowStateDTO: Decodable {
    let id: String
    let name: String
    let type: String
    let color: String?
}

struct CommentDTO: Decodable {
    let id: String
    let body: String
    let url: String?
    let createdAt: Date?
    let updatedAt: Date?
    let user: LinearUserDTO?
}

struct CommentMutationPayload: Decodable {
    let success: Bool
    let comment: CommentDTO?
}

struct LinearCommentCreateData: Decodable {
    let commentCreate: CommentMutationPayload
}

struct LinearCommentsData: Decodable {
    let comments: CommentConnection

    struct CommentConnection: Decodable {
        let nodes: [CommentDTO]
    }
}

struct IssueDTO: Decodable {
    struct LabelEdges: Decodable {
        let nodes: [LabelDTO]
    }

    let id: String
    let identifier: String
    let title: String
    let description: String?
    let priority: Int?
    let priorityLabel: String?
    let url: String?
    let createdAt: Date?
    let updatedAt: Date?
    let state: IssueStateDTO?
    let assignee: LinearUserDTO?
    let labels: LabelEdges?
    let team: TeamDTO?
}
