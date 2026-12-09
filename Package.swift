// swift-tools-version: 6.2
//
//  Package.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import PackageDescription

// MARK: - Shared Swift settings

let swiftSettings: [SwiftSetting] = [.enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                                     .enableUpcomingFeature("InferIsolatedConformances")]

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

                      dependencies: [.package(url: "https://github.com/modelcontextprotocol/swift-sdk", from: "0.12.1"),
                                     .package(url: "https://github.com/swift-server/swift-service-lifecycle",
                                              from: "2.13.0"),
                                     .package(url: "https://github.com/apple/swift-log", from: "1.14.0"),
                                     .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.0")],

                      // MARK: - Targets

                      targets: [// MARK: ARCMCPModels — Domain entities + shared error types

                          .target(name: "ARCMCPModels",
                                  path: "Sources/ARCMCPModels",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPNetworking — URLSession-based HTTP transport with retry

                          .target(name: "ARCMCPNetworking",
                                  dependencies: ["ARCMCPModels"],
                                  path: "Sources/ARCMCPNetworking",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPValidators — Pure validators (branch + commit conventions)

                          .target(name: "ARCMCPValidators",
                                  dependencies: ["ARCMCPModels"],
                                  path: "Sources/ARCMCPValidators",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPLinear — Linear GraphQL data layer

                          .target(name: "ARCMCPLinear",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking"],
                                  path: "Sources/ARCMCPLinear",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPGitHub — GitHub REST data layer

                          .target(name: "ARCMCPGitHub",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking"],
                                  path: "Sources/ARCMCPGitHub",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPCore — Use cases, DI containers, MCP tool registry

                          .target(name: "ARCMCPCore",
                                  dependencies: ["ARCMCPModels",
                                                 "ARCMCPNetworking",
                                                 "ARCMCPValidators",
                                                 "ARCMCPLinear",
                                                 "ARCMCPGitHub",
                                                 .product(name: "MCP", package: "swift-sdk"),
                                                 .product(name: "Logging", package: "swift-log"),
                                                 .product(name: "ServiceLifecycle",
                                                          package: "swift-service-lifecycle")],
                                  path: "Sources/ARCMCPCore",
                                  swiftSettings: swiftSettings),

                          // MARK: ARCMCPMocks — Test doubles + JSON fixtures (shared across test targets)

                          .target(name: "ARCMCPMocks",
                                  dependencies: ["ARCMCPModels", "ARCMCPNetworking", "ARCMCPCore"],
                                  path: "Sources/ARCMCPMocks",
                                  resources: [.process("Fixtures")],
                                  swiftSettings: swiftSettings),

                          // MARK: arc-mcp — stdio MCP executable

                          .executableTarget(name: "arc-mcp",
                                            dependencies: ["ARCMCPCore",
                                                           .product(name: "MCP", package: "swift-sdk"),
                                                           .product(name: "Logging", package: "swift-log"),
                                                           .product(name: "ServiceLifecycle",
                                                                    package: "swift-service-lifecycle")],
                                            path: "Sources/arc-mcp",
                                            swiftSettings: swiftSettings),

                          // MARK: - Tests

                          .testTarget(name: "ARCMCPModelsTests",
                                      dependencies: ["ARCMCPModels"],
                                      path: "Tests/ARCMCPModelsTests",
                                      swiftSettings: swiftSettings),
                          .testTarget(name: "ARCMCPNetworkingTests",
                                      dependencies: ["ARCMCPNetworking", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPNetworkingTests",
                                      swiftSettings: swiftSettings),
                          .testTarget(name: "ARCMCPValidatorsTests",
                                      dependencies: ["ARCMCPValidators"],
                                      path: "Tests/ARCMCPValidatorsTests",
                                      swiftSettings: swiftSettings),
                          .testTarget(name: "ARCMCPLinearTests",
                                      dependencies: ["ARCMCPLinear", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPLinearTests",
                                      swiftSettings: swiftSettings),
                          .testTarget(name: "ARCMCPGitHubTests",
                                      dependencies: ["ARCMCPGitHub", "ARCMCPMocks"],
                                      path: "Tests/ARCMCPGitHubTests",
                                      swiftSettings: swiftSettings),
                          .testTarget(name: "ARCMCPCoreTests",
                                      dependencies: ["ARCMCPCore",
                                                     "ARCMCPMocks",
                                                     .product(name: "Logging", package: "swift-log"),
                                                     .product(name: "ServiceLifecycleTestKit",
                                                              package: "swift-service-lifecycle")],
                                      path: "Tests/ARCMCPCoreTests",
                                      swiftSettings: swiftSettings)],

                      // MARK: - Swift Language

                      swiftLanguageModes: [.v6])
