# Publishing `arc-linear-github-mcp`

End-to-end release runbook. Covers PyPI distribution via Trusted Publishing
and submission to the official Model Context Protocol Registry.

---

## 0. One-time setup

Do these once per maintainer machine / GitHub repo.

### PyPI Trusted Publishing (OIDC)

No long-lived tokens. PyPI mints short-lived credentials in the workflow.

1. https://pypi.org/manage/account/publishing/ → **Add a new pending
   publisher**:
   - PyPI Project Name: `arc-linear-github-mcp`
   - Owner: `arclabs-studio`
   - Repository name: `ARCLinearGitHub-MCP`
   - Workflow name: `release.yml`
   - Environment name: `pypi`
2. https://test.pypi.org/manage/account/publishing/ → repeat with environment
   `testpypi`.
3. In the GitHub repo, create two **Environments** (`Settings → Environments`):
   - `testpypi` — no reviewers required.
   - `pypi` — add yourself as a required reviewer; this gates the prod publish.

### Local toolchain

```bash
uv --version    # >= 0.4
gh --version    # for tag pushes and releases
```

---

## 1. Cut a beta (e.g. `0.2.0b1`)

```bash
# 1. Make sure pyproject.toml version matches the tag you are about to push.
grep '^version' pyproject.toml

# 2. Update CHANGELOG.md — add a section for the new version with today's date.
$EDITOR CHANGELOG.md

# 3. Commit + tag.
git add pyproject.toml CHANGELOG.md
git commit -m "chore(release): prepare 0.2.0b1"
git tag v0.2.0b1
git push origin HEAD
git push origin v0.2.0b1
```

The `release.yml` workflow:

- Verifies `pyproject.toml` version matches the tag (fails fast otherwise).
- Builds sdist + wheel with `uv build`.
- Publishes to **TestPyPI** automatically.
- **Skips the PyPI job** because the tag is a pre-release (`b1`).

### Smoke test the TestPyPI artifact

```bash
# Run the published beta from TestPyPI directly:
uvx --index-url https://test.pypi.org/simple/ \
    --index-strategy unsafe-best-match \
    --prerelease=allow \
    arc-linear-github-mcp==0.2.0b1
```

The server should print the FastMCP banner on stderr and block on stdin (it
speaks MCP over stdio). `Ctrl+C` exits cleanly.

If the server boots, promote to real PyPI by either:

- **Recommended** — re-run the workflow against the same tag via
  `gh workflow run release.yml -f tag=v0.2.0b1`, after manually editing the
  workflow's `if:` gate to allow pre-releases, **or**
- Cut a stable tag (`v0.2.0`) when ready — the workflow then publishes to
  TestPyPI **and** PyPI (after manual approval on the `pypi` environment).

> For the first beta, stop at TestPyPI. Promote to real PyPI only when the
> install flow is proven end-to-end via at least one Claude Desktop / Claude
> Code / Cursor configuration.

---

## 2. Cut a stable release (e.g. `0.2.0`)

```bash
# Update pyproject.toml + CHANGELOG.md to 0.2.0 / today's date.
git commit -am "chore(release): 0.2.0"
git tag v0.2.0
git push origin HEAD v0.2.0
```

`release.yml`:

1. Builds the artifact.
2. Publishes to TestPyPI.
3. Waits for manual approval on the `pypi` environment.
4. Publishes to PyPI.

After the workflow finishes:

```bash
# Verify the stable release is the default install:
uvx arc-linear-github-mcp --help

# And that the beta is no longer the default:
pip index versions arc-linear-github-mcp
```

Create a GitHub Release pointing at the tag and paste the CHANGELOG section
into the body.

---

## 3. Submit / update the MCP Registry listing

The registry lives at https://registry.modelcontextprotocol.io. The canonical
manifest is `server.json` at the repo root.

1. Verify `server.json` `version` matches `pyproject.toml` version.
2. Verify `packages[0].version` matches the PyPI release you just shipped.
3. Submit via the publisher CLI (preferred) or by opening a PR to
   [`modelcontextprotocol/registry`](https://github.com/modelcontextprotocol/registry):

   ```bash
   # Install once:
   npm install -g @modelcontextprotocol/registry-cli

   # Publish:
   mcp-registry publish ./server.json
   ```

   The CLI prompts for GitHub OAuth (matching the `io.github.arclabs-studio/...`
   namespace).

4. For pre-releases keep the `_meta.io.modelcontextprotocol.registry/publisher-provided.is_prerelease`
   flag set to `true`. Flip it to `false` once stable.

### When the schema URL changes

The `$schema` field in `server.json` is pinned to a dated version
(`2025-12-11`). If the registry tooling complains the schema is outdated, fetch
the README at the registry repo and update the URL — do not hand-edit field
names without re-validating.

---

## 4. Rollback

PyPI does not allow re-uploading the same version. If a release is broken:

1. **Yank** the bad version on PyPI (does not delete; hides from default
   resolution): https://pypi.org/manage/project/arc-linear-github-mcp/releases/
2. Bump the version (`0.2.0b2` for a beta, `0.2.1` for a patch).
3. Publish the fix following Section 1 or 2.

For the registry: re-run `mcp-registry publish` with the new version. Past
versions remain queryable; the latest wins by default.

---

## 5. Release checklist

Copy into the PR description for each release:

```
- [ ] pyproject.toml version bumped
- [ ] CHANGELOG.md entry added with today's date
- [ ] server.json version + packages[0].version match pyproject
- [ ] Local `uv build` succeeds, no warnings
- [ ] Tag pushed
- [ ] TestPyPI publish succeeded
- [ ] `uvx --index-url https://test.pypi.org/simple/ ... arc-linear-github-mcp==X.Y.ZbN` boots
- [ ] (stable only) PyPI publish approved + succeeded
- [ ] (stable only) `uvx arc-linear-github-mcp` boots from default index
- [ ] GitHub Release created with CHANGELOG body
- [ ] MCP Registry submission succeeded
```
