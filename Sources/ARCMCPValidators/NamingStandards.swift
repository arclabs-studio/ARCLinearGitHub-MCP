//
//  NamingStandards.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - NamingStandards

/// Naming constants and regex patterns shared by every MCP tool.
///
/// Every value is a verbatim port of `src/arc_linear_github_mcp/config/standards.py`
/// so the Swift implementation is byte-compatible with the Python regex semantics.
public enum NamingStandards {
    public static let branchPattern: String =
        #"^(feature|bugfix|hotfix|docs|spike|release)/(?:([A-Z]+-\d+)-)?([a-z0-9]+(?:-[a-z0-9]+)*)$"#

    public static let commitPattern: String =
        #"^(feat|fix|docs|style|refactor|perf|test|chore|build|ci|revert)(?:\(([a-z0-9-]+)\))?:\s+(.+)$"#

    public static let issueIDPattern: String = #"^[A-Z]+-\d+$"#

    public static let pullRequestTitlePattern: String =
        #"^(Feature|Bugfix|Hotfix|Docs|Spike|Release)/([A-Z]+-\d+):\s+(.+)$"#

    public static let reservedBranchNames: Set<String> = ["main", "master", "develop", "HEAD"]

    public static let maxCommitSubjectLength: Int = 100

    public static let linearPriorityLevels: [Int: String] = [0: "No priority",
                                                             1: "Urgent",
                                                             2: "High",
                                                             3: "Normal",
                                                             4: "Low"]

    public static let linearDefaultStates: [String] = ["Backlog",
                                                       "Todo",
                                                       "In Progress",
                                                       "In Review",
                                                       "Done",
                                                       "Canceled"]
}
