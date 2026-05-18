"""Tests for GitHubClient retry behavior on transient failures."""

from __future__ import annotations

import asyncio

import httpx
import pytest
import respx

from arc_linear_github_mcp.clients.github import GitHubClient, GitHubClientError
from arc_linear_github_mcp.config.settings import Settings


@pytest.fixture(autouse=True)
def no_backoff_sleep(monkeypatch: pytest.MonkeyPatch) -> None:
    """Skip the exponential-backoff sleep so the test suite stays fast."""
    real_sleep = asyncio.sleep

    async def _fast_sleep(delay: float) -> None:
        # tenacity calls asyncio.sleep with the backoff delay; collapse it to 0
        await real_sleep(0)

    monkeypatch.setattr(asyncio, "sleep", _fast_sleep)


@pytest.fixture
def settings() -> Settings:
    return Settings(
        linear_api_key="lin_api_test",
        github_token="ghp_test",
        github_org="test-org",
        default_project="TEST",
        default_repo="TestRepo",
    )


class TestGitHubRetry:
    @pytest.mark.asyncio
    async def test_retries_on_5xx_then_succeeds(
        self,
        settings: Settings,
        respx_mock: respx.MockRouter,
    ) -> None:
        route = respx_mock.get("https://api.github.com/repos/test-org/TestRepo").mock(
            side_effect=[
                httpx.Response(503, text="overloaded"),
                httpx.Response(
                    200,
                    json={
                        "id": 1,
                        "name": "TestRepo",
                        "full_name": "test-org/TestRepo",
                        "default_branch": "main",
                        "html_url": "https://github.com/test-org/TestRepo",
                        "private": False,
                    },
                ),
            ]
        )

        client = GitHubClient(settings)
        repo = await client.get_repository("TestRepo")

        assert repo.default_branch == "main"
        assert route.call_count == 2
        await client.close()

    @pytest.mark.asyncio
    async def test_gives_up_after_three_attempts(
        self,
        settings: Settings,
        respx_mock: respx.MockRouter,
    ) -> None:
        route = respx_mock.get("https://api.github.com/repos/test-org/TestRepo").mock(
            return_value=httpx.Response(503, text="still overloaded")
        )

        client = GitHubClient(settings)
        with pytest.raises(GitHubClientError) as exc_info:
            await client.get_repository("TestRepo")

        assert exc_info.value.status_code == 503
        assert route.call_count == 3
        await client.close()

    @pytest.mark.asyncio
    async def test_404_is_not_retried(
        self,
        settings: Settings,
        respx_mock: respx.MockRouter,
    ) -> None:
        route = respx_mock.get("https://api.github.com/repos/test-org/TestRepo").mock(
            return_value=httpx.Response(404, json={"message": "Not Found"})
        )

        client = GitHubClient(settings)
        with pytest.raises(GitHubClientError) as exc_info:
            await client.get_repository("TestRepo")

        assert exc_info.value.status_code == 404
        assert route.call_count == 1  # no retry on permanent failures
        await client.close()

    @pytest.mark.asyncio
    async def test_429_is_retried(
        self,
        settings: Settings,
        respx_mock: respx.MockRouter,
    ) -> None:
        route = respx_mock.get("https://api.github.com/repos/test-org/TestRepo").mock(
            side_effect=[
                httpx.Response(429, text="slow down"),
                httpx.Response(
                    200,
                    json={
                        "id": 1,
                        "name": "TestRepo",
                        "full_name": "test-org/TestRepo",
                        "default_branch": "main",
                        "html_url": "https://github.com/test-org/TestRepo",
                        "private": False,
                    },
                ),
            ]
        )

        client = GitHubClient(settings)
        repo = await client.get_repository("TestRepo")

        assert repo.default_branch == "main"
        assert route.call_count == 2
        await client.close()
