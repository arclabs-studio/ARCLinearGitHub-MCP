//
//  HTTPRequestTests.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import Foundation
import Testing
@testable import ARCMCPNetworking

// MARK: - HTTPRequestTests

@Suite(.tags(.unit))
struct HTTPRequestTests {
    @Test("makeURLRequest copies method, headers, body and timeout") func makeURLRequest() throws {
        let url = try #require(URL(string: "https://api.linear.app/graphql"))
        let body = Data("{\"query\":\"{viewer{id}}\"}".utf8)
        let sut = HTTPRequest(method: .post,
                              url: url,
                              headers: ["Authorization": "key", "Content-Type": "application/json"],
                              body: body)
        let request = sut.makeURLRequest(timeout: 30)
        #expect(request.httpMethod == "POST")
        #expect(request.url == url)
        #expect(request.httpBody == body)
        #expect(request.timeoutInterval == 30)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "key")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test("HTTPMethod raw values") func httpMethodRawValues() {
        #expect(HTTPMethod.get.rawValue == "GET")
        #expect(HTTPMethod.post.rawValue == "POST")
        #expect(HTTPMethod.patch.rawValue == "PATCH")
        #expect(HTTPMethod.delete.rawValue == "DELETE")
        #expect(HTTPMethod.put.rawValue == "PUT")
    }

    @Test("HTTPResponse.isSuccess covers full 2xx range") func responseSuccessRange() {
        for code in 200 ... 299 {
            #expect(HTTPResponse(statusCode: code, headers: [:], body: Data()).isSuccess)
        }
        #expect(!HTTPResponse(statusCode: 199, headers: [:], body: Data()).isSuccess)
        #expect(!HTTPResponse(statusCode: 300, headers: [:], body: Data()).isSuccess)
    }
}
