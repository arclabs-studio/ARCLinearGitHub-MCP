//
//  ServerInfo.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 08/12/2026.
//

// MARK: - ServerInfo

/// Identity that `arc-mcp` advertises to MCP clients during `initialize`.
///
/// This is the single source of truth for the server name, version and instructions.
public enum ServerInfo {
    /// Server name reported in `serverInfo.name`.
    public static let name = "ARCLinearGitHub-MCP"

    /// Server version reported in `serverInfo.version`. Keep in sync with the latest release tag.
    public static let version = "1.1.0"

    /// Instructions sent to the client in the `initialize` result.
    public static let instructions = "Linear + GitHub workflow tools for ARC Labs Studio."
}
