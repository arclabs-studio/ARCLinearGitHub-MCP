"""Tests for workflow MCP tools.

Covers the unique value of this MCP: cross-API orchestration in
`workflow_start_feature`. Linear methods are stubbed via AsyncMock on the
workspace_registry-cached client; GitHub HTTP traffic is intercepted with
respx so the real REST shape is exercised.
"""

from __future__ import annotations

from typing import Any
from unittest.mock import AsyncMock, patch

import httpx
import pytest
import respx
from mcp.server.fastmcp import FastMCP

from arc_linear_github_mcp.clients.linear import LinearClientError
from arc_linear_github_mcp.models.linear import Issue, IssueState, Team
from arc_linear_github_mcp.tools.workflow import register_workflow_tools


@pytest.fixture
def mcp_server() -> FastMCP:
    """Build a fresh FastMCP with workflow tools registered."""
    server = FastMCP(name="test")
    register_workflow_tools(server)
    return server


async def _call(server: FastMCP, name: str, kwargs: dict[str, Any]) -> dict:
    """Invoke a registered tool's inner function directly.

    FastMCP.call_tool serializes the response to ContentBlocks for transport.
    Tests want the raw dict, so we reach into the tool manager.
    """
    tool = server._tool_manager.get_tool(name)
    assert tool is not None, f"Tool '{name}' not registered"
    return await tool.fn(**kwargs)


def _fake_issue(identifier: str = "TEST-1", title: str = "Add login") -> Issue:
    return Issue.model_validate(
        {
            "id": "issue-uuid-1",
            "identifier": identifier,
            "title": title,
            "description": None,
            "priority": 3,
            "priorityLabel": "Normal",
            "url": f"https://linear.app/test/issue/{identifier}",
            "createdAt": "2026-05-18T00:00:00Z",
            "updatedAt": "2026-05-18T00:00:00Z",
            "state": IssueState(id="state-1", name="Todo", type="unstarted", color="#fff"),
            "team": Team(id="team-1", name="Test", key="TEST"),
        }
    )


def _fake_team() -> Team:
    return Team(id="team-1", name="Test", key="TEST")


@pytest.fixture
def patch_linear_client():
    """Stub the LinearClient returned by the workspace registry."""
    mock_client = AsyncMock()
    mock_client.get_team_by_key.return_value = _fake_team()
    mock_client.create_issue.return_value = _fake_issue()

    with patch(
        "arc_linear_github_mcp.tools.workflow.get_workspace_registry"
    ) as mock_registry_getter:
        registry = AsyncMock()
        registry.resolve_client_for_team.return_value = mock_client
        mock_registry_getter.return_value = registry
        yield mock_client


@pytest.fixture
def github_routes(respx_mock: respx.MockRouter) -> respx.MockRouter:
    """Pre-route the GitHub REST calls used by workflow_start_feature."""
    base = "https://api.github.com"

    respx_mock.get(f"{base}/repos/test-org/TestRepo/branches/feature/TEST-1-add-login").mock(
        return_value=httpx.Response(404, json={"message": "Not Found"})
    )
    respx_mock.get(f"{base}/repos/test-org/TestRepo").mock(
        return_value=httpx.Response(
            200,
            json={
                "id": 1,
                "name": "TestRepo",
                "full_name": "test-org/TestRepo",
                "default_branch": "main",
                "html_url": "https://github.com/test-org/TestRepo",
                "description": None,
                "private": False,
            },
        )
    )
    respx_mock.get(f"{base}/repos/test-org/TestRepo/branches/main").mock(
        return_value=httpx.Response(
            200,
            json={
                "name": "main",
                "commit": {"sha": "abc123"},
                "protected": False,
            },
        )
    )
    respx_mock.post(f"{base}/repos/test-org/TestRepo/git/refs").mock(
        return_value=httpx.Response(
            201,
            json={
                "ref": "refs/heads/feature/TEST-1-add-login",
                "object": {"sha": "def456"},
            },
        )
    )
    return respx_mock


class TestWorkflowStartFeature:
    @pytest.mark.asyncio
    async def test_happy_path_creates_issue_and_branch(
        self,
        mcp_server: FastMCP,
        patch_linear_client: AsyncMock,
        github_routes: respx.MockRouter,
    ) -> None:
        payload = await _call(mcp_server, "workflow_start_feature", {"title": "Add login"})

        assert payload["success"] is True
        assert payload["issue"]["identifier"] == "TEST-1"
        assert payload["branch"]["name"] == "feature/TEST-1-add-login"
        assert "git checkout feature/TEST-1-add-login" in "\n".join(payload["next_steps"])

    @pytest.mark.asyncio
    async def test_partial_failure_when_branch_exists(
        self,
        mcp_server: FastMCP,
        patch_linear_client: AsyncMock,
        respx_mock: respx.MockRouter,
    ) -> None:
        base = "https://api.github.com"
        respx_mock.get(f"{base}/repos/test-org/TestRepo/branches/feature/TEST-1-add-login").mock(
            return_value=httpx.Response(
                200,
                json={
                    "name": "feature/TEST-1-add-login",
                    "commit": {"sha": "abc123"},
                    "protected": False,
                },
            )
        )

        payload = await _call(mcp_server, "workflow_start_feature", {"title": "Add login"})

        assert payload["success"] is True
        assert payload["issue"]["identifier"] == "TEST-1"
        assert payload["branch"]["already_exists"] is True
        assert "already exists" in payload["message"]

    @pytest.mark.asyncio
    async def test_linear_failure_short_circuits_github(
        self,
        mcp_server: FastMCP,
        respx_mock: respx.MockRouter,
    ) -> None:
        mock_client = AsyncMock()
        mock_client.get_team_by_key.return_value = _fake_team()
        mock_client.create_issue.side_effect = LinearClientError("workspace boom")

        with patch(
            "arc_linear_github_mcp.tools.workflow.get_workspace_registry"
        ) as mock_registry_getter:
            registry = AsyncMock()
            registry.resolve_client_for_team.return_value = mock_client
            mock_registry_getter.return_value = registry

            payload = await _call(mcp_server, "workflow_start_feature", {"title": "Add login"})

        assert payload["success"] is False
        assert "workspace boom" in payload["error"]
        assert all(not route.called for route in respx_mock.routes)

    @pytest.mark.asyncio
    async def test_team_not_found_returns_error(
        self,
        mcp_server: FastMCP,
    ) -> None:
        mock_client = AsyncMock()
        mock_client.get_team_by_key.return_value = None

        with patch(
            "arc_linear_github_mcp.tools.workflow.get_workspace_registry"
        ) as mock_registry_getter:
            registry = AsyncMock()
            registry.resolve_client_for_team.return_value = mock_client
            mock_registry_getter.return_value = registry

            payload = await _call(mcp_server, "workflow_start_feature", {"title": "Add login"})

        assert payload["success"] is False
        assert "not found" in payload["error"].lower()


class TestWorkflowValidators:
    """These don't touch the network — just sanity-check the wiring."""

    @pytest.mark.asyncio
    async def test_validate_branch_name_valid(self, mcp_server: FastMCP) -> None:
        payload = await _call(
            mcp_server,
            "workflow_validate_branch_name",
            {"branch_name": "feature/PROJ-1-test"},
        )
        assert payload["is_valid"] is True
        assert payload["branch_type"] == "feature"
        assert payload["issue_id"] == "PROJ-1"

    @pytest.mark.asyncio
    async def test_validate_commit_message_invalid(self, mcp_server: FastMCP) -> None:
        payload = await _call(
            mcp_server,
            "workflow_validate_commit_message",
            {"message": "Added new feature"},
        )
        assert payload["is_valid"] is False
