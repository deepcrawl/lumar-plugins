# Agent instructions

This repo packages Lumar's analytics skills and MCP connection as a plugin for
Claude Code, Cursor and OpenAI Codex. It holds no application code.

## Skills are a mirror

`plugins/lumar-analytics/packaged-skills/` is a copy of the skills the Lumar MCP server
serves to MCP clients. They are written and reviewed in the server's repository,
which is private, and copied here from it after each server release. A skill
edited here is overwritten by the next copy, and one added here is never served
by the server.

When a copy arrives, give each added skill a row in the README skills table,
remove the row of each deleted one, and release the plugin with
`/release-plugin`: a new skill is a minor bump, changed skills a patch.

## One plugin, three hosts

Each host reads its own manifest and marketplace, and all three connect to the
same MCP server:

| Host        | Plugin manifest              | Marketplace                        | MCP server from              | Skills from                   |
| :---------- | :--------------------------- | :--------------------------------- | :--------------------------- | :---------------------------- |
| Claude Code | `.claude-plugin/plugin.json` | `.claude-plugin/marketplace.json`  | `mcpServers` in the manifest | the MCP server, never a file  |
| Cursor      | `.cursor-plugin/plugin.json` | `.cursor-plugin/marketplace.json`  | `mcp.json`                   | `packaged-skills/` (`skills`) |
| Codex       | `.codex-plugin/plugin.json`  | `.agents/plugins/marketplace.json` | `mcp.json`                   | `packaged-skills/` (`skills`) |

Claude Code loads the skills the MCP server serves, so its plugin is the
connection alone. It would also load any `skills/` directory in the plugin as a
second, ungated copy of each skill, which is why the packaged copy is named
`packaged-skills/` and only the Cursor and Codex manifests point at it.

`name`, `version` and `description` are the same in all three manifests, and the
two MCP declarations name the same server. Hosts only offer an update when
`version` changes, so every change to what the plugin ships goes out with a
version bump and a `CHANGELOG.md` entry (`/release-plugin`).

## Checks

`scripts/validate.sh` checks all of the above, the skill frontmatter, the README
skills table and `claude plugin validate --strict`. CI runs it on every pull
request, and a hook runs it without the Claude Code step after each edit. Run it
before opening a pull request.

## README

The README is customer-facing: US English, written for someone installing the
plugin. The Lumar MCP server's authentication, toolsets and tools are documented
at <https://api-docs.lumar.io/docs/lumar-mcp/overview>, so the README links
there and keeps no copy of that reference.

## Pull requests

Conventional Commits titles with the plugin as scope, for example
`feat(lumar-analytics): add the crawl comparison skill`. Open pull requests as
drafts. Add the `no-jira` label when no Jira ticket is referenced. Never commit
a user key or service-account key, including in an `mcp.json` edited for local
testing.
