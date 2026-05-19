//
//  GitRef.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - GitRef

/// Git reference returned by `POST /repos/{owner}/{repo}/git/refs`.
public struct GitRef: Codable, Sendable, Hashable {
    public let ref: String
    public let objectSHA: String
    public let url: String?

    public init(ref: String, objectSHA: String, url: String? = nil) {
        self.ref = ref
        self.objectSHA = objectSHA
        self.url = url
    }
}
