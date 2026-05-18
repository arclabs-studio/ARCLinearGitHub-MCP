//
//  HTTPRequest.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation

// MARK: - HTTPRequest

/// Value-type description of an HTTP request the `HTTPClient` will execute.
///
/// `headers` and `queryItems` are simple dictionaries / arrays so that callers can compose
/// requests without dealing with Foundation primitives directly.
public struct HTTPRequest: Sendable, Hashable {
    public let method: HTTPMethod
    public let url: URL
    public let headers: [String: String]
    public let body: Data?

    public init(method: HTTPMethod, url: URL, headers: [String: String] = [:], body: Data? = nil) {
        self.method = method
        self.url = url
        self.headers = headers
        self.body = body
    }
}

public extension HTTPRequest {
    /// Build a `URLRequest` ready to feed into `URLSession.data(for:)`.
    func makeURLRequest(timeout: TimeInterval) -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method.rawValue
        request.httpBody = body
        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }
        return request
    }
}
