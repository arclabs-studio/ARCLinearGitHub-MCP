"""LinearGitHub-MCP Server.

An MCP Server for integrating Linear and GitHub with naming convention enforcement.
"""

import asyncio
import atexit

from mcp.server.fastmcp import FastMCP

from arc_linear_github_mcp.clients.workspace_registry import get_workspace_registry
from arc_linear_github_mcp.tools.github import register_github_tools
from arc_linear_github_mcp.tools.linear import register_linear_tools
from arc_linear_github_mcp.tools.workflow import register_workflow_tools

# Create the FastMCP server
mcp = FastMCP(name="LinearGitHub-MCP")

# Register all tools
register_linear_tools(mcp)
register_github_tools(mcp)
register_workflow_tools(mcp)


def _shutdown() -> None:
    """Close cached Linear clients on process exit.

    The workspace registry caches LinearClient instances for the lifetime of the
    process (intentional — avoids re-handshaking on every tool call). On exit we
    drain them so any pending httpx transport state is released cleanly.
    """
    try:
        registry = get_workspace_registry()
    except Exception:
        return
    try:
        asyncio.run(registry.close_all())
    except RuntimeError:
        # Loop already running (e.g. inside another async context) — best-effort skip
        pass
    except Exception:
        # Shutdown must never raise
        pass


def main() -> None:
    """Run the MCP server."""
    atexit.register(_shutdown)
    mcp.run()


if __name__ == "__main__":
    main()
