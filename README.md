# Lumar plugins for AI agents

Lumar analytics for AI assistants and coding agents. The skills cover **AI Visibility** (audits, competitor benchmarks, share-of-voice and sentiment trends, prompt and page investigation, brand and provider management) and **Lumar Analyze** (crawl health, reports, URL investigation, exports, tasks, crawls, segments, project settings, custom metrics, integrations). They run on the Lumar MCP server at `https://mcp.lumar.io/mcp`, so any MCP-capable client can connect to it.

Plugin packaging is provided for Claude Code, Cursor, and OpenAI Codex. Clients without a plugin format, such as Perplexity, connect to the MCP server directly and get the same skills from the server.

Each host reads its own manifest (`.claude-plugin/`, `.cursor-plugin/`, or `.codex-plugin/`). Cursor and Codex load the skills packaged in this repo. Claude Code loads the same skills from the Lumar MCP server, so its plugin only sets up the connection.

## Plugins

| Plugin            | Description                                                                                        |
| :---------------- | :------------------------------------------------------------------------------------------------- |
| `lumar-analytics` | Lumar analytics skills for AI Visibility and Lumar Analyze, backed by the unified Lumar MCP server |

## Quickstart — Claude Code

### Option A: Install from Marketplace (recommended)

1. **Install the plugin** inside Claude Code (2.1.275 or later):

   ```
   /plugin install lumar-analytics --marketplace deepcrawl/lumar-plugins
   ```

   On an older version, run `/plugin marketplace add deepcrawl/lumar-plugins`, then run `/plugin`, open the **Marketplaces** section, select **lumar-plugins**, and install `lumar-analytics`.

2. **Authenticate the Lumar MCP server** — run `/mcp` inside Claude Code and follow the browser auth flow. The plugin wires up `https://mcp.lumar.io/mcp`; on first connect you'll be sent to log in with your Lumar account.

3. **Use a skill** — skills auto-trigger from natural language. Just describe what you want.

   Claude Code gets the skills from the Lumar MCP server, which sends only the ones your connection's toolsets can run and keeps them current with each server release. This needs Claude Code 2.1.331 or later with [skills from MCP servers](https://code.claude.com/docs/en/mcp#use-skills-from-mcp-servers) turned on: it is on by default when you sign in on a Pro, Max, or Ultra plan, an admin turns it on for Team and Enterprise plans, and it is not yet available with an API key, on Amazon Bedrock or Google Vertex AI, in `claude -p`, or in the Agent SDK. Where it is off, Claude still reaches the same workflows: the server tells it which skill fits a request, and it reads that skill as an MCP resource.

   **AI Visibility**

   - "Audit AI Visibility for `<brand>`" → `ai-visibility-audit`
   - "How does `<brand>` compare to its competitors in AI search?" → `competitor-benchmark`
   - "Set up AI Visibility tracking for `<brand>`" → `topic-bootstrap`
   - "Why did prompt `<id>` score low? What did ChatGPT actually say?" → `prompt-investigation`
   - "Why did our visibility drop last week? Trend the score over 90 days" → `visibility-trend`
   - "Why does `<url>` score so low? Evaluate this page" → `page-evaluation`
   - "Merge these duplicate brands — they're the same company" → `brand-curation`
   - "Connect Google Search Console to my AI Visibility project" → `gsc-setup`
   - "Add Claude to this project's AI providers" → `provider-management`

   **Lumar Analyze**

   - "How is my last crawl doing? Show me the top issues" → `analyze-crawl-health`
   - "Why did the URL count drop between the last two crawls?" → `analyze-crawl-comparison`
   - "Drill into duplicate pages — filter by status 200 and create a task" → `analyze-report-deep-dive`
   - "What's wrong with `<url>`? Show me the resource detail" → `analyze-url-investigation`
   - "Export the broken links report as CSV" → `analyze-export`
   - "What SEO tasks are open and what's overdue?" → `analyze-task-review`
   - "Run a new crawl now on `<project>`" → `analyze-run-crawl`
   - "Create a segment for 404 product pages" → `analyze-segment-management`
   - "Run a single-page request for `<url>`" → `analyze-single-page-request`
   - "Generate a custom metric for pricing schema" → `analyze-custom-metrics`
   - "Create a Jira ticket for this task" → `analyze-jira-ticketing`
   - "Create a new SEO project for `<domain>`" → `analyze-project-admin`

### Option B: Install from a local clone

```bash
git clone https://github.com/deepcrawl/lumar-plugins.git
```

Then inside Claude Code:

```
/plugin marketplace add /path/to/lumar-plugins
```

and install `lumar-analytics` from the **Marketplaces** view. Run `/mcp` to authenticate.

## Quickstart — Cursor

Cursor reads `.cursor-plugin/marketplace.json` at the repo root and the per-plugin manifest at `plugins/lumar-analytics/.cursor-plugin/plugin.json`.

1. **Add the plugin marketplace** in Cursor — open the Cursor plugin manager and add `deepcrawl/lumar-plugins` as a marketplace source (or point Cursor at a local clone of this repo).

2. **Install `lumar-analytics`** from the marketplace listing.

3. **Authenticate the Lumar MCP server** — open Cursor's **MCP** settings, find the `lumar` server provisioned by the plugin, and complete the OAuth flow in your browser.

4. **Use a skill** — same natural-language triggers as Claude Code (see the prompt examples above and the skills table below).

## Quickstart — Codex

Codex reads `.agents/plugins/marketplace.json` at the repo root and the per-plugin manifest at `plugins/lumar-analytics/.codex-plugin/plugin.json`.

1. **Add the marketplace** from your shell:

   ```bash
   codex plugin marketplace add deepcrawl/lumar-plugins
   ```

   (Or point at a local clone: `codex plugin marketplace add /path/to/lumar-plugins`.)

2. **Install `lumar-analytics`** from your shell, or run `/plugins` inside Codex CLI and install it from the marketplace:

   ```bash
   codex plugin add lumar-analytics@lumar-plugins
   ```

3. **Authenticate the Lumar MCP server** — Codex will prompt on first install (`ON_INSTALL` policy) and run the browser OAuth flow against `https://mcp.lumar.io/mcp`.

4. **Use a skill** — same natural-language triggers as Claude Code and Cursor.

## Quickstart — Perplexity

Perplexity has no plugin marketplace, so it connects to the Lumar MCP server directly as a custom remote connector. Custom connectors need a paid Perplexity plan (Pro, Max, or Enterprise).

1. **Open connector settings.** Click your profile in the lower left, choose **All settings**, then **Connectors**.
2. **Add the connector.** Click **+ Custom connector**, choose **Remote**, and enter:
   - **Name:** `Lumar`
   - **MCP server URL:** `https://mcp.lumar.io/mcp`
   - **Authentication:** `OAuth`. Leave Client ID and Client Secret empty; the Lumar server supports dynamic client registration.
   - **Transport:** `Streamable HTTP`
3. **Acknowledge the risk notice and click Add.**
4. **Sign in.** Click the new Lumar connector card. A browser window opens the Lumar login, then the Lumar consent screen.
5. **Choose Compact V2 and your toolsets on the consent screen.** Compact V2 is recommended for Perplexity: it keeps the tool list to three tools and lets Perplexity find the bundled workflow skills through `lumar_find`. See [Compact and Native tool surfaces](https://api-docs.lumar.io/docs/lumar-mcp/tool-surfaces) and [Toolsets](https://api-docs.lumar.io/docs/lumar-mcp/authentication-and-toolsets#toolsets).
6. **Turn the connector on in each thread.** On the prompt page, enable **Lumar** under sources before asking. If Perplexity answers from web results instead, the connector is off for that thread.

Perplexity does not install the skill files in this repository. The same skills are served by the MCP server itself, so ask in natural language, for example "Run an AI Visibility audit for my brand" or "What are the top issues on my last crawl?"

Access still requires the MCP Server subscription addon on your Lumar account. Perplexity asks you to confirm before it runs any action that changes data.

## Skills

| Skill                              | Description                                                                                                                                  |
| :--------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------- |
| `ai-visibility-audit`              | Snapshot a brand's AI Visibility — headline score, topic coverage, citations vs mentions, provider breakdown                                 |
| `competitor-benchmark`             | Compare the primary brand against tracked competitors across topics, citation share, and mention quality                                     |
| `topic-bootstrap`                  | Onboard a new brand — create the project, propose a topic + prompt set, bulk-create up to 50 topics atomically                               |
| `prompt-investigation`             | Drill into a single prompt — full AI answers, search queries, citations, mentions, and competitor positioning                                |
| `visibility-trend`                 | Trace visibility score over time, attribute movement to specific topics, flag step changes                                                   |
| `analyze-crawl-health`             | Lumar Analyze CrawlOverview-style snapshot — top issue reports, category health trend, segment status                                        |
| `analyze-crawl-comparison`         | Explain why results changed between two crawls, starting from the settings each crawl actually ran with                                      |
| `analyze-report-deep-dive`         | Filter URLs inside one Analyze report by metric predicates; optionally create a tracked remediation task                                     |
| `analyze-url-investigation`        | Resource-Detail-style view of one URL — crawl metrics, stored HTML, accessibility, site speed, GSC, structured data                          |
| `analyze-export`                   | Async CSV/XML export of a report (or filtered subset) with a polling handoff so the conversation stays responsive                            |
| `analyze-task-review`              | List and prioritise Analyze remediation tasks; optionally update status, priority, assignees, deadlines, or close tasks                      |
| `analyze-run-crawl`                | Check remaining credits, queue an Analyze crawl outside the schedule, and hand back the new crawl id + dashboard link                        |
| `analyze-segment-management`       | Create, update, or delete Analyze segments from structured CrawlUrl filter rules                                                             |
| `analyze-single-page-request`      | Run or inspect Single Page Requester jobs, override common per-run settings, and read HTML or named result documents inline                  |
| `analyze-custom-metrics`           | Generate, test, and link AI-assisted custom metric containers to Analyze projects                                                            |
| `analyze-jira-ticketing`           | Generate task ticket details and link Analyze remediation tasks to existing or new Jira issues                                               |
| `analyze-project-admin`            | Create, update, or clone Analyze projects with the common crawl settings exposed by MCP                                                      |
| `brand-curation`                   | Curate the AI Visibility brand list — merge variants, promote the right primary, classify Own/Competitor/Other, attach domains               |
| `page-evaluation`                  | Deep-dive one URL's content evaluation — aggregated scores, LLM reasoning, per-snippet precision, per-competitor uniqueness, GSC queries     |
| `gsc-setup`                        | Connect a Google Search Console property to an AI Visibility project so page runs unlock real-search-query relevance scoring                 |
| `provider-management`              | List the AI provider catalog, manage per-project provider links, sync with subscription — flags the `aiProvidersSyncWithSubscription` caveat |
| `analyze-custom-report-management` | Create, update, or delete saved Analyze custom reports — filters, column groups, sort                                                        |
| `analyze-project-settings`         | Inspect and edit a project's full crawl settings with a read → patch → verify loop, including bulk changes across projects                   |
| `analyze-report-adjustment`        | Adjust a report's scoring direction and weight, exclude it from scoring, or restore its defaults                                             |
| `analyze-schedule-history`         | Check whether a crawl schedule ran and why a scheduled crawl was skipped or failed to start                                                  |
| `analyze-segment-preview`          | Preview how many URLs match proposed segment filters before saving — works in read-only sessions                                             |
| `analyze-source-integrations`      | Configure Logz.io / Splunk log connections and project queries, or bind an Adobe Analytics report suite                                      |
| `analyze-topic-configuration`      | Manage content relevance topic configurations — descriptions, keywords, thresholds, enable / disable                                         |
| `sentiment-themes`                 | Explain theme-by-theme AI sentiment for a brand, with the exact statements and sources behind each score                                     |
| `account-member-admin`             | Invite, remove, or change the role of account members, and change account-wide settings such as time zone or crawl proxy                   |

## MCP server

The `lumar-analytics` plugin auto-configures one MCP server:

| Server  | URL                        | Purpose                                                                            |
| :------ | :------------------------- | :--------------------------------------------------------------------------------- |
| `lumar` | `https://mcp.lumar.io/mcp` | Unified Lumar MCP — exposes opt-in toolsets per product surface and trust boundary |

Interactive clients sign in with OAuth. On first connect the host opens a browser login to your Lumar account, then a consent screen where you choose which toolsets the connection gets and which tool surface it uses. Access requires the **MCP Server subscription addon** on at least one of your active Lumar accounts. Headless clients, such as CI jobs and scheduled agents, can use a Lumar service-account key instead.

The Lumar API documentation is the reference for the server and is updated with every release:

- [Authentication and toolsets](https://api-docs.lumar.io/docs/lumar-mcp/authentication-and-toolsets) covers OAuth, user keys, service-account keys, what each toolset grants, and how to scope a connection to some of them.
- [Compact and Native tool surfaces](https://api-docs.lumar.io/docs/lumar-mcp/tool-surfaces) explains the two ways the server presents its tools. The skills in this plugin name operation IDs, which work on both.
- [Using the Lumar MCP server](https://api-docs.lumar.io/docs/lumar-mcp/usage) has example prompts, interactive views, quota checks, and troubleshooting.

The server returns each tool's description and input schema on `tools/list`, which is the canonical tool reference.

### Pointing at a different MCP URL (staging / self-hosted / scoped)

The plugin defaults to production (`https://mcp.lumar.io/mcp`), but the URL is just a value in `plugins/lumar-analytics/mcp.json`. You can override it for any host by editing that file in a **local clone** of this repo and installing the plugin from the local path instead of the GitHub marketplace.

Common reasons to override:

- Staging server (e.g. `https://mcp.staging.lumar.io/mcp`) while testing pre-release toolsets
- A scoped URL like `https://mcp.lumar.io/mcp/x/ai-visibility:read,analyze:read` to restrict the connector to selected read-only surfaces
- A self-hosted or tunnelled MCP endpoint (`http://localhost:8787/mcp`, an ngrok URL, etc.)

Edit `plugins/lumar-analytics/mcp.json`:

```json
{
  "mcpServers": {
    "lumar": {
      "type": "http",
      "url": "https://mcp.staging.lumar.io/mcp"
    }
  }
}
```

If your custom endpoint needs extra headers (e.g. forcing a toolset scope without changing the path), add a `headers` block:

```json
{
  "mcpServers": {
    "lumar": {
      "type": "http",
      "url": "https://mcp.lumar.io/mcp",
      "headers": {
        "X-MCP-Toolsets": "ai-visibility:read,analyze:read"
      }
    }
  }
}
```

For a headless service-account connection, set the credential through the host's secret or environment-variable support when available. If the host only accepts literal headers, use its local MCP configuration or keep the edited plugin file uncommitted, and replace the placeholder below; never commit the real key:

```json
{
  "mcpServers": {
    "lumar": {
      "type": "http",
      "url": "https://mcp.lumar.io/mcp/x/analyze:read,analyze:write",
      "headers": {
        "Authorization": "Bearer lmr_sa_<serviceAccountId>_<secret>"
      }
    }
  }
}
```

`x-api-key: lmr_sa_<serviceAccountId>_<secret>` is an equivalent fallback for service-account keys when `Authorization` is not set. Toolset selection still comes from the scoped URL or `X-MCP-Toolsets` header; the service account's Lumar role remains the final authorization boundary.

#### Example — Cursor with a local checkout pointing at staging

1. Clone this repo locally:

   ```bash
   git clone https://github.com/deepcrawl/lumar-plugins.git ~/src/lumar-plugins
   ```

2. Edit `~/src/lumar-plugins/plugins/lumar-analytics/mcp.json` and change the `url` to your target — for example:

   ```json
   {
     "mcpServers": {
       "lumar": {
         "type": "http",
         "url": "https://mcp.staging.lumar.io/mcp"
       }
     }
   }
   ```

3. In Cursor, open the plugin manager and add the local checkout as a marketplace source — point it at `~/src/lumar-plugins` (the repo root, where `.cursor-plugin/marketplace.json` lives).

4. Install `lumar-analytics` from that marketplace listing. Cursor now provisions an MCP server named `lumar` pointed at your overridden URL.

5. Open Cursor's **MCP** settings, find the `lumar` server, and run the OAuth flow — it will hit whichever host you configured (staging, self-hosted, etc.) instead of production.

The same approach works for Claude Code (`/plugin marketplace add /path/to/lumar-plugins`) and Codex (`codex plugin marketplace add /path/to/lumar-plugins`) — the only thing that changes between hosts is the install command; the `mcp.json` override is shared.

> Keep your local edit on a branch (or just don't commit `mcp.json`) so a `git pull` doesn't clobber it — and remember to switch back to production before opening any PRs against this repo.

## Requirements

- Claude Code, Cursor, **or** Codex (with plugin support). Claude Code 2.1.331 or later to load the skills from the MCP server
- A [Lumar](https://www.lumar.io) account with the **MCP Server subscription addon** enabled, plus entitlements for the products whose toolsets you want to use (AI Visibility and/or Lumar Analyze)
- Browser available on first connect when using interactive OAuth; headless clients can use a user key or service-account key instead

## Contributing

The skills are written and released with the Lumar MCP server, then copied here, so a pull request that edits a file under `plugins/lumar-analytics/packaged-skills/` is overwritten by the next release. Please [open an issue](https://github.com/deepcrawl/lumar-plugins/issues) for a skill that is wrong or missing. Changes to the manifests, the marketplaces, and this README are welcome as pull requests. `scripts/validate.sh` runs the checks CI runs.

## Privacy

The plugin connects your assistant to the Lumar MCP server, which reads and changes data in your Lumar account on your behalf. See the [Lumar Privacy Policy](https://www.lumar.io/privacy-policy/).

## License

MIT
