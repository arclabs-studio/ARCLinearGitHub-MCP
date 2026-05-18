//
//  StubURLProtocol.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import os

// MARK: - StubURLProtocol

/// Test-only `URLProtocol` that drives every request through a Sendable handler.
///
/// Configure a custom `URLSession` with `configuration.protocolClasses = [StubURLProtocol.self]`,
/// then call `register(_:)` from the test to supply the response factory.
public final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    public typealias Handler = @Sendable (URLRequest) -> Result<(HTTPURLResponse, Data), Error>

    // MARK: Static state

    private static let handlerLock = OSAllocatedUnfairLock<Handler?>(initialState: nil)

    // MARK: Static API

    public static func register(_ handler: @escaping Handler) {
        handlerLock.withLock { $0 = handler }
    }

    public static func reset() {
        handlerLock.withLock { $0 = nil }
    }

    // MARK: URLProtocol overrides

    override public class func canInit(with _: URLRequest) -> Bool {
        true
    }

    override public class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override public func startLoading() {
        guard let handler = Self.handlerLock.withLock({ $0 }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        }
        switch handler(request) {
        case let .success((response, data)):
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case let .failure(error):
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override public func stopLoading() {}
}

// MARK: - Session factory

public enum StubURLSession {
    public static func make() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: config)
    }
}
