# ARCLinearGitHubMCP Makefile
# ARC Labs Studio Swift Package conventions

.PHONY: help lint format fix build build-release test test-parallel coverage docs run clean

help:
	@echo "ARCLinearGitHubMCP — Available commands:"
	@echo "  make lint           — Run SwiftLint"
	@echo "  make format         — Run SwiftFormat (dry-run)"
	@echo "  make fix            — Apply SwiftFormat"
	@echo "  make build          — Build all targets (debug)"
	@echo "  make build-release  — Build arc-mcp executable in release mode"
	@echo "  make test           — Run all tests"
	@echo "  make test-parallel  — Run all tests in parallel"
	@echo "  make coverage       — Run tests with code coverage"
	@echo "  make docs           — Generate DocC documentation for ARCMCPCore"
	@echo "  make run            — Run arc-mcp from .build/release"
	@echo "  make clean          — Clean build artifacts"

lint:
	@if command -v swiftlint >/dev/null 2>&1; then \
		swiftlint lint --config .swiftlint.yml; \
	else \
		echo "⚠️  SwiftLint not installed: brew install swiftlint"; exit 1; \
	fi

format:
	@if command -v swiftformat >/dev/null 2>&1; then \
		swiftformat Sources Tests --config .swiftformat --lint; \
	else \
		echo "⚠️  SwiftFormat not installed: brew install swiftformat"; exit 1; \
	fi

fix:
	@if command -v swiftformat >/dev/null 2>&1; then \
		swiftformat --config .swiftformat Sources Tests; \
	else \
		echo "⚠️  SwiftFormat not installed: brew install swiftformat"; exit 1; \
	fi

build:
	@swift build

build-release:
	@swift build -c release --product arc-mcp

test:
	@swift test --no-parallel

test-parallel:
	@swift test --parallel

coverage:
	@swift test --no-parallel --enable-code-coverage

docs:
	@swift package generate-documentation --target ARCMCPCore

run: build-release
	@./.build/release/arc-mcp

clean:
	@rm -rf .build DerivedData .swiftpm/xcode
	@echo "✓ Build artifacts removed"
