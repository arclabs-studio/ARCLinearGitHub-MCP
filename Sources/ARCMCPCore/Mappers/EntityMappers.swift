//
//  EntityMappers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import Foundation
import MCP

// MARK: - Linear mappers

extension Issue {
    /// Mirrors `Issue.to_dict()` in `models/linear.py`.
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .string(id),
                              "identifier": .string(identifier),
                              "title": .string(title),
                              "description": description.flatMap(Value.string),
                              "priority": .int(priority.rawValue),
                              "priority_label": priorityLabel.flatMap(Value.string),
                              "state": state.flatMap { Value.string($0.name) },
                              "assignee": assignee.flatMap { Value.string($0.name) },
                              "labels": .array(labels.map { .string($0.name) }),
                              "url": url.flatMap(Value.string),
                              "created_at": ValueBuilders.isoDate(createdAt),
                              "updated_at": ValueBuilders.isoDate(updatedAt)])
    }
}

extension WorkflowState {
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .string(id),
                              "name": .string(name),
                              "type": .string(type)])
    }
}

extension Label {
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .string(id),
                              "name": .string(name),
                              "color": color.flatMap(Value.string)])
    }
}

extension Team {
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .string(id),
                              "name": .string(name),
                              "key": .string(key)])
    }
}

extension LinearWorkspace {
    func toMCPValue() -> Value {
        ValueBuilders.object(["workspace": .string(name),
                              "teams": .array(teams.map { $0.toMCPValue() })])
    }
}

extension Comment {
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .string(id),
                              "body": .string(body),
                              "url": url.flatMap(Value.string),
                              "user": user.flatMap { Value.string($0.name) },
                              "created_at": ValueBuilders.isoDate(createdAt),
                              "updated_at": ValueBuilders.isoDate(updatedAt)])
    }
}

// MARK: - GitHub mappers

extension Branch {
    /// Mirrors `Branch.to_dict()` in `models/github.py`.
    func toMCPValue() -> Value {
        ValueBuilders.object(["name": .string(name),
                              "sha": sha.flatMap(Value.string),
                              "protected": .bool(isProtected)])
    }
}

extension Repository {
    func toMCPValue() -> Value {
        ValueBuilders.object(["id": .int(id),
                              "name": .string(name),
                              "full_name": .string(fullName),
                              "description": description.flatMap(Value.string),
                              "url": .string(htmlURL),
                              "default_branch": .string(defaultBranch),
                              "private": .bool(isPrivate)])
    }
}

extension PullRequest {
    /// Mirrors `PullRequest.to_dict()` in `models/github.py`.
    func toMCPValue() -> Value {
        ValueBuilders.object(["number": .int(number),
                              "title": .string(title),
                              "body": body.flatMap(Value.string),
                              "state": .string(state),
                              "url": .string(htmlURL),
                              "head_branch": .string(head.ref),
                              "base_branch": .string(base.ref),
                              "author": user.flatMap { Value.string($0.login) },
                              "draft": .bool(isDraft),
                              "merged": .bool(isMerged),
                              "created_at": ValueBuilders.isoDate(createdAt),
                              "updated_at": ValueBuilders.isoDate(updatedAt)])
    }
}

// MARK: - Optional binding for cleaner mappers

private extension Optional where Wrapped == String {
    /// `nil.map(.string)` is annoying — use `?.map(Value.string)` instead.
    func mapToValue() -> Value? {
        map { .string($0) }
    }
}
