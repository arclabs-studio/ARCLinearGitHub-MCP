//
//  LinearMapping.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation

// MARK: - DTO → entity mapping

extension LinearUserDTO {
    func toEntity() -> LinearUser {
        LinearUser(id: id, name: name, email: email, displayName: displayName)
    }
}

extension TeamDTO {
    func toEntity() -> Team {
        Team(id: id, name: name, key: key)
    }
}

extension LabelDTO {
    func toEntity() -> Label {
        Label(id: id, name: name, color: color)
    }
}

extension IssueStateDTO {
    func toEntity() -> IssueState {
        IssueState(id: id, name: name, type: type, color: color)
    }
}

extension WorkflowStateDTO {
    func toEntity() -> WorkflowState {
        WorkflowState(id: id, name: name, type: type, color: color)
    }
}

extension CommentDTO {
    func toEntity() -> Comment {
        Comment(id: id,
                body: body,
                url: url,
                createdAt: createdAt,
                updatedAt: updatedAt,
                user: user?.toEntity())
    }
}

extension IssueDTO {
    func toEntity() -> Issue {
        Issue(id: id,
              identifier: identifier,
              title: title,
              description: description,
              priority: Priority(rawValue: priority ?? Priority.normal.rawValue) ?? .normal,
              priorityLabel: priorityLabel,
              state: state?.toEntity(),
              assignee: assignee?.toEntity(),
              creator: nil,
              labels: labels?.nodes.map { $0.toEntity() } ?? [],
              project: nil,
              team: team?.toEntity(),
              url: url,
              createdAt: createdAt,
              updatedAt: updatedAt)
    }
}
