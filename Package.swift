// swift-tools-version: 6.0
//
//  Package.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import PackageDescription

let package = Package(name: "ARCLinearGitHubMCP",

                      // MARK: - Platforms

                      platforms: [.macOS(.v14)],

                      // MARK: - Products

                      products: [.executable(name: "arc-mcp", targets: ["arc-mcp"]),
                                 .library(name: "ARCMCPCore", targets: ["ARCMCPCore"]),
                                 .library(name: "ARCMCPModels", targets: ["ARCMCPModels"]),
                                 .library(name: "ARCMCPNetworking", targets: ["ARCMCPNetworking"]),
                                 .library(name: "ARCMCPValidators", targets: ["ARCMCPValidators"]),
                                 .library(name: "ARCMCPLinear", targets: ["ARCMCPLinear"]),
                                 .library(name: "ARCMCPGitHub", targets: ["ARCMCPGitHub"]),
                                 .library(name: "ARCMCPMocks", targets: ["ARCMCPMocks"])],

                      // MARK: - Dependencies

                      dependencies: [.package(url: "https://github.com/modelcontextprotocol/swift-sdk", from: "0.12.0"),
                                     .package(url: "https://github.com/apple/swift-log", from: "1.5.0"),
                                     .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.0")],

                      // MARK: - Targets

                      targets: [// MARK: ARCMCPModels — Domain entities + shared error types

                          .target(name: "ARCMCPModels",
                                  path: "Sources/ARCMCPModels"),

                          // MARK: ARCMCPNetworking — URLSession-based HTTP transport with retry

                          .target(name: "ARCMCPNetworking",
                                  dependencies: ["ARCMCPModels"],
                                  path: "Sources/ARCMCPNetworking"),

                          // MARK: ARCMCPValidators — Pure validators (branch + commit conventions)

                          .target(name: "ARCMCPValidators",
                                  dependencies: ["ARCMCPModels"],
                                  path: "Sources/ARCMCPValidators"),

                          // MARK: ARCMCPLinear — Linear GraphQL data layer

                          .target(name: "ARCMCPLinear",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking"],
                                  path: "Sources/ARCMCPLinear"),

                          // MARK: ARCMCPGitHub — GitHub REST data layer

                          .target(name: "ARCMCPGitHub",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking"],
                                  path: "Sources/ARCMCPGitHub"),

                          // MARK: ARCMCPCore — Use cases, DI containers, MCP tool registry

                          .target(name: "ARCMCPCore",
                                  dependencies: ["ARCMCPModels",
                                                 "ARCMCPNetworking",
                                                 "ARCMCPValidators",
                                                 "ARCMCPLinear",
                                                 "ARCMCPGitHub",
                                                 .product(name: "MCP", package: "swift-sdk"),
                                                 .product(name: "Logging", package: "swift-log")],
                                  path: "Sources/ARCMCPCore"),

                          // MARK: ARCMCPMocks — Test doubles + JSON fixtures (shared across test targets)

                          .target(name: "ARCMCPMocks",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking", "ARCMCPCore"],
                                  path: "Sources/ARCMCPMocks",
                                  resources: [.process("Fixtures")]),

                          // MARK: arc-mcp — stdio MCP executable

                          .executableTarget(name: "arc-mcp",
                                            dependencies: ["ARCMCPCore",
                                                           .product(name: "MCP", package: "swift-sdk"),
                                                           .product(name: "Logging", package: "swift-log")],
                                            path: "Sources/arc-mcp"),

                          // MARK: - Tests

                          .testTarget(name: "ARCMCPModelsTests",
                                      dependencies: ["ARCMCPModels"],
                                      path: "Tests/ARCMCPModelsTests"),
                          .testTarget(name: "ARCMCPNetworkingTests",
                                      dependencies: ["ARCMCPNetworking", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPNetworkingTests"),
                          .testTarget(name: "ARCMCPValidatorsTests",
                                      dependencies: ["ARCMCPValidators"],
                                      path: "Tests/ARCMCPValidatorsTests"),
                          .testTarget(name: "ARCMCPLinearTests",
                                      dependencies: ["ARCMCPLinear", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPLinearTests"),
                          .testTarget(name: "ARCMCPGitHubTests",
                                      dependencies: ["ARCMCPGitHub", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPGitHubTests"),
                          .testTarget(name: "ARCMCPCoreTests",
                                      dependencies: ["ARCMCPCore", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPCoreTests")],

                      // MARK: - Swift Language

                      swiftLanguageModes: [.v6])
