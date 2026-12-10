//
//  LinearQueries.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - LinearQueries

/// Static GraphQL query and mutation strings ported verbatim from
/// `src/arc_linear_github_mcp/clients/linear.py`.
public enum LinearQueries {
    public static let viewer = """
    query Viewer {
        viewer { id name email displayName }
    }
    """

    public static let teams = """
    query Teams {
        teams { nodes { id name key } }
    }
    """

    public static let workflowStates = """
    query WorkflowStates($teamId: ID!) {
        workflowStates(filter: { team: { id: { eq: $teamId } } }) {
            nodes { id name type color }
        }
    }
    """

    public static let issueFragment = """
    id
    identifier
    title
    description
    priority
    priorityLabel
    url
    createdAt
    updatedAt
    state { id name type color }
    assignee { id name email displayName }
    labels { nodes { id name color } }
    team { id name key }
    """

    public static let issues = """
    query Issues($first: Int!, $filter: IssueFilter!) {
        issues(first: $first, filter: $filter) { nodes { \(issueFragment) } }
    }
    """

    public static let issueByID = """
    query Issue($id: String!) {
        issue(id: $id) { \(issueFragment) }
    }
    """

    public static let issueByIdentifier = """
    query IssueByIdentifier($filter: IssueFilter!) {
        issues(filter: $filter, first: 1) { nodes { \(issueFragment) } }
    }
    """

    public static let issueCreate = """
    mutation CreateIssue($input: IssueCreateInput!) {
        issueCreate(input: $input) {
            success
            issue { \(issueFragment) }
        }
    }
    """

    public static let issueUpdate = """
    mutation UpdateIssue($id: String!, $input: IssueUpdateInput!) {
        issueUpdate(id: $id, input: $input) {
            success
            issue { \(issueFragment) }
        }
    }
    """

    public static let labels = """
    query Labels($teamId: ID!) {
        issueLabels(filter: { team: { id: { eq: $teamId } } }) {
            nodes { id name color }
        }
    }
    """

    public static let users = """
    query Users {
        users { nodes { id name email displayName } }
    }
    """

    public static let commentFragment = """
    id
    body
    url
    createdAt
    updatedAt
    user { id name email displayName }
    """

    public static let commentCreate = """
    mutation CommentCreate($input: CommentCreateInput!) {
        commentCreate(input: $input) {
            success
            comment { \(commentFragment) }
        }
    }
    """

    public static let commentsByIssue = """
    query Comments($issueId: ID!, $first: Int!) {
        comments(filter: { issue: { id: { eq: $issueId } } }, first: $first) {
            nodes { \(commentFragment) }
        }
    }
    """
}
