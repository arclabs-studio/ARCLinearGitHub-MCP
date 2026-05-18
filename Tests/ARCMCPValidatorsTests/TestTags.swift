//
//  TestTags.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Testing

// MARK: - Test tags shared across ARCMCPValidators suites

extension Tag {
    @Tag static var unit: Self
    @Tag static var integration: Self
    @Tag static var critical: Self
}
