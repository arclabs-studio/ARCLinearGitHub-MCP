//
//  WorkflowToolHandlers.swift
//  ARCLinearGitHubMCP
//
//  Created by ARC Labs Studio on 18/05/2026.
//

import ARCMCPModels
import ARCMCPValidators
import Foundation
import MCP

// MARK: - WorkflowToolHandlers

enum WorkflowToolHandlers {
    static func handle(name: String,
                       arguments: [String: Value]?,
                       dependencies: AppDependencies) async -> CallTool.Result? {
        let args = ArgumentAccess(arguments)
        switch name {
        case "workflow_start_feature": return await startFeature(args, dependencies)
        case "workflow_validate_branch_name": return validateBranchName(args)
        case "workflow_validate_commit_message": return validateCommitMessage(args)
        case "workflow_generate_branch_name": return generateBranchName(args)
        case "workflow_generate_commit_message": return generateCommitMessage(args)
        case "workflow_get_conventions": return getConventions()
        default: return nil
        }
    }
}

// MARK: - Composite handler

private extension WorkflowToolHandlers {
    static func startFeature(_ args: ArgumentAccess, _ deps: AppDependencies) async -> CallTool.Result {
        await safely {
            let title = try args.requireString("title")
            let description = args.string("description")
            let project = args.string("project")
            let repo = args.string("repo")
            let priority = args.priority("priority") ?? .normal
            let branchTypeRaw = args.string("branch_type") ?? "feature"
            guard let branchType = BranchType(rawValue: branchTypeRaw) else {
                return ResponseEnvelope.failure(error: "Invalid branch type '\(branchTypeRaw)'")
            }
            let useCase = StartFeatureUseCase(dependencies: deps)
            let outcome = try await useCase(title: title,
                                            description: description,
                                            project: project,
                                            repo: repo,
                                            priority: priority,
                                            branchType: branchType)
            return successPayload(outcome)
        }
    }

    static func successPayload(_ outcome: StartFeatureOutcome) -> Value {
        var branchPayload: Value = .null
        if let branch = outcome.createdBranch {
            if outcome.branchAlreadyExisted {
                branchPayload = .object(["name": .string(branch.name),
                                         "already_exists": .bool(true)])
            } else {
                branchPayload = branch.toMCPValue()
            }
        }
        let message = outcome.branchAlreadyExisted
            ? "Issue \(outcome.issue.identifier) created. "
                + "Branch '\(outcome.branchName)' already exists."
            : "Created issue \(outcome.issue.identifier) "
                + "and branch '\(outcome.branchName)'"
        let nextSteps: Value = .array([.string("git fetch origin"),
                                       .string("git checkout \(outcome.branchName)"),
                                       .string("# Start working on your feature"),
                                       .string("# When ready, create a PR linking to \(outcome.issue.identifier)")])
        return ResponseEnvelope.success(["issue": outcome.issue.toMCPValue(),
                                         "branch": branchPayload,
                                         "branch_name": .string(outcome.branchName),
                                         "message": .string(message),
                                         "next_steps": nextSteps])
    }
}

// MARK: - Pure handlers

private extension WorkflowToolHandlers {
    static func validateBranchName(_ args: ArgumentAccess) -> CallTool.Result {
        do {
            let branchName = try args.requireString("branch_name")
            let result = BranchValidator.validate(branchName)
            let branchTypeValue: Value = result.branchType.flatMap { Value.string($0.rawValue) } ?? .null
            let validTypes = BranchType.allCases.map(\.rawValue).sorted()
            var payload: [String: Value] = ["is_valid": .bool(result.isValid),
                                            "branch_type": branchTypeValue,
                                            "issue_id": result.issueID.flatMap(Value.string) ?? .null,
                                            "description": result.description.flatMap(Value.string) ?? .null,
                                            "error": result.error.flatMap(Value.string) ?? .null,
                                            "suggestions": .array(result.suggestions.map { .string($0) }),
                                            "valid_types": .array(validTypes.map { .string($0) })]
            payload["message"] = .string(branchValidationMessage(result))
            return ResponseEnvelope.callToolResult(.object(payload))
        } catch let error as MCPDomainError {
            return ResponseEnvelope.errorResult(error.message)
        } catch {
            return ResponseEnvelope.errorResult(String(describing: error))
        }
    }

    static func validateCommitMessage(_ args: ArgumentAccess) -> CallTool.Result {
        do {
            let message = try args.requireString("message")
            let result = CommitValidator.validate(message)
            let commitTypeValue: Value = result.commitType.flatMap { Value.string($0.rawValue) } ?? .null
            let validTypes = CommitType.allCases.map(\.rawValue).sorted()
            var payload: [String: Value] = ["is_valid": .bool(result.isValid),
                                            "commit_type": commitTypeValue,
                                            "scope": result.scope.flatMap(Value.string) ?? .null,
                                            "subject": result.subject.flatMap(Value.string) ?? .null,
                                            "error": result.error.flatMap(Value.string) ?? .null,
                                            "suggestions": .array(result.suggestions.map { .string($0) }),
                                            "valid_types": .array(validTypes.map { .string($0) })]
            payload["message"] = .string(commitValidationMessage(result))
            return ResponseEnvelope.callToolResult(.object(payload))
        } catch let error as MCPDomainError {
            return ResponseEnvelope.errorResult(error.message)
        } catch {
            return ResponseEnvelope.errorResult(String(describing: error))
        }
    }

    static func generateBranchName(_ args: ArgumentAccess) -> CallTool.Result {
        do {
            let typeRaw = try args.requireString("branch_type")
            let description = try args.requireString("description")
            let issueID = args.string("issue_id")
            let name = try BranchNameComposer.compose(type: typeRaw,
                                                      description: description,
                                                      issueID: issueID)
            let components: Value = .object(["type": .string(typeRaw),
                                             "issue_id": issueID.flatMap(Value.string) ?? .null,
                                             "description": .string(description)])
            let payload: Value = ResponseEnvelope.success(["branch_name": .string(name),
                                                           "components": components])
            return ResponseEnvelope.callToolResult(payload)
        } catch let error as MCPDomainError {
            let validTypes = BranchType.allCases.map(\.rawValue).sorted()
            let failure = ResponseEnvelope.failure(error: error.message,
                                                   extra: ["valid_types": .array(validTypes.map { .string($0) })])
            return ResponseEnvelope.callToolResult(failure)
        } catch {
            return ResponseEnvelope.errorResult(String(describing: error))
        }
    }

    static func generateCommitMessage(_ args: ArgumentAccess) -> CallTool.Result {
        do {
            let typeRaw = try args.requireString("commit_type")
            let subject = try args.requireString("subject")
            let scope = args.string("scope")
            guard let type = CommitType(rawValue: typeRaw) else {
                let validTypes = CommitType.allCases.map(\.rawValue).sorted()
                let valid = validTypes.joined(separator: ", ")
                let failure = ResponseEnvelope.failure(error: "Invalid commit type '\(typeRaw)'. Valid types: \(valid)",
                                                       extra: ["valid_types": .array(validTypes.map { .string($0) })])
                return ResponseEnvelope.callToolResult(failure)
            }
            let message = try CommitValidator.generate(type: type, subject: subject, scope: scope)
            let components: Value = .object(["type": .string(typeRaw),
                                             "scope": scope.flatMap(Value.string) ?? .null,
                                             "subject": .string(subject)])
            let payload: Value = ResponseEnvelope.success(["commit_message": .string(message),
                                                           "components": components])
            return ResponseEnvelope.callToolResult(payload)
        } catch CommitValidatorError.emptySubject {
            return ResponseEnvelope.errorResult("Subject cannot be empty")
        } catch let error as MCPDomainError {
            return ResponseEnvelope.errorResult(error.message)
        } catch {
            return ResponseEnvelope.errorResult(String(describing: error))
        }
    }

    static func getConventions() -> CallTool.Result {
        let branchTypes = BranchType.allCases.map(\.rawValue).sorted()
        let commitTypes = CommitType.allCases.map(\.rawValue).sorted()
        let branchExamples: [Value] = [.string("feature/PROJ-123-user-authentication"),
                                       .string("bugfix/PROJ-456-login-crash"),
                                       .string("hotfix/PROJ-789-auth-fix"),
                                       .string("docs/update-readme"),
                                       .string("spike/swiftui-animations"),
                                       .string("release/1.2.0")]
        let commitExamples: [Value] = [.string("feat(auth): add user authentication"),
                                       .string("fix(map): resolve annotation crash"),
                                       .string("docs(readme): update installation steps"),
                                       .string("refactor: simplify auth flow")]
        let commitRules: [Value] = [.string("Subject should be lowercase"),
                                    .string("No period at the end of subject"),
                                    .string("Maximum 100 characters for first line"),
                                    .string("Use imperative mood (add, fix, update, not added, fixed, updated)")]
        let prExamples: [Value] = [.string("Feature/PROJ-123: User Authentication"),
                                   .string("Bugfix/PROJ-456: Login Crash Fix"),
                                   .string("Hotfix/PROJ-789: Token Refresh Fix")]
        let branchNaming: Value = .object(["format": .string("<type>/<issue-id>-<description>"),
                                           "types": .array(branchTypes.map { .string($0) }),
                                           "examples": .array(branchExamples)])
        let commitFormat: Value = .object(["format": .string("<type>(<scope>): <subject>"),
                                           "types": .array(commitTypes.map { .string($0) }),
                                           "examples": .array(commitExamples),
                                           "rules": .array(commitRules)])
        let prNaming: Value = .object(["format": .string("<Type>/<Issue-ID>: <Title>"),
                                       "examples": .array(prExamples)])
        let linearPriority: Value = .object(["1": .string("Urgent"),
                                             "2": .string("High"),
                                             "3": .string("Normal (default)"),
                                             "4": .string("Low")])
        let payload: Value = .object(["branch_naming": branchNaming,
                                      "commit_format": commitFormat,
                                      "pr_naming": prNaming,
                                      "linear_priority": linearPriority])
        return ResponseEnvelope.callToolResult(payload)
    }

    // swiftlint:enable function_body_length

    static func branchValidationMessage(_ result: BranchValidationResult) -> String {
        if result.isValid {
            let typeName = result.branchType?.rawValue ?? "branch"
            if let issueID = result.issueID {
                return "Valid \(typeName) branch for issue \(issueID)"
            }
            return "Valid \(typeName) branch"
        }
        return "Invalid branch name: \(result.error ?? "")"
    }

    static func commitValidationMessage(_ result: CommitValidationResult) -> String {
        if result.isValid {
            let typeName = result.commitType?.rawValue ?? "commit"
            if let scope = result.scope, !scope.isEmpty {
                return "Valid \(typeName) commit with scope '\(scope)'"
            }
            return "Valid \(typeName) commit"
        }
        return "Invalid commit message: \(result.error ?? "")"
    }
}
