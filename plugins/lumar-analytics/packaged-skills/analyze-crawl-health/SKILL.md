---
name: analyze-crawl-health
description: Snapshot a Lumar Analyze crawl — overall health, top issue reports by count, category health trend, and segment status. Use this skill whenever someone asks for a crawl summary, "how is my site doing in Lumar Analyze?", "what are the top issues on my last crawl?", "show me my crawl dashboard", or wants a fast read of a finished crawl. Also trigger when users mention technical SEO health, accessibility/SEO/site-speed issue counts, or want to know whether the health score is trending up or down.
---

# Analyze Crawl Health Snapshot

Produce a structured snapshot of a Lumar Analyze crawl: identity, total URLs, top issue reports, category health trend over time, and segment generation status. Designed to mirror the Core UI's CrawlOverview dashboard.

## Parameters

- **project_or_crawl**: Project name, domain, or a specific crawl reference ("latest", crawl ID). Often "my last crawl".
- **segment**: Optional segment name to scope the snapshot.
- **category**: Optional report category for the health trend (e.g. `security`, `page_speed`, `internal_links`, `page_content`, `structured_data`, `geo_discovery`, or a parent `rankability`/`discoverability`/`experience`/`geo_technical`/`all`). Default: derive from the crawl's `reportCategoriesSnapshot`.

## Step 0: Resolve account, project, and crawl

1. `analyze_list_projects` with `query` filtering by the user-supplied name/domain. Omit `accountId`: the tool picks the account when the user has only one Analyze account, and returns candidates to ask about when there are several. System admins have no default account — resolve it by name with `lumar_search_accounts` or use a known `accountId`. If multiple projects match, ask. Never silently pick.
2. Take the crawl from the same response: use the project's `lastFinishedCrawl.id` from that same response as the `crawlId`, unless the user named a crawl. Call `analyze_list_crawls` only for an older crawl, and say so if `lastFinishedCrawl` is null (the project has never finished a crawl). Note the `crawlId` and the project's `coreUIUrl` for the deliverable.

## Step 1: Headline numbers and category snapshot

Issue Step 1 + Step 2 in **parallel** — they're independent reads once `crawlId` is known. Step 3 depends on Step 1 unless the user named a category: the worst-scoring category comes from Step 1's `reportCategoriesSnapshot`, so only batch Step 3 in when the category is already known.

1. `analyze_get_crawl_summary` (`crawlId`) — captures crawl metadata (URL count, status, run time), `reportCategoriesSnapshot` (per-category scores), and `crawlSegments` generation status.
2. `analyze_list_reports` (`crawlId`, `issuesOnly: true`, `limit: 30`) — the crawl's issue reports, ranked by total times weight as the Lumar app ranks them. Pass `segmentId` if scoping.
3. `analyze_get_health_trend` (`projectId`, `reportCategoryCode`, optional `segmentId`, optional `limit` — default and max 30). To compare several categories, pass up to 10 codes in `reportCategoryCodes` in one call instead of one call each; the result lists `trends` by code. Returns the most recent N trend points, newest first. If the user gave a category, use it. Otherwise pick the worst-scoring category from `reportCategoriesSnapshot` (it's the most useful trend to show). Fall back to a leaf code (e.g. `security`) if `all` returns an empty trend — the project doesn't aggregate at that level.

## Step 2: Synthesise

The Step 1 report list arrives ranked by the selected `reportType` count (`basic` by default) times the report's weight, biggest first; every row carries all four counts (`basic`/`added`/`removed`/`missing`). Bucket into:

- **Top 5 issues** — the first five rows.
- **Category leaders / laggards** — match each report's `reportTemplate.primaryReportCategoryCode` against `reportCategoriesSnapshot` and call out which category contributes the most issues.

Trend: from `analyze_get_health_trend` output (newest point first), compute the newest score vs the oldest point in the returned window. Annotate direction and any single-bucket move ≥ 5 points.

## Step 3: Segment status (optional)

`crawlSegments` nodes carry generation timestamps, not a status enum: `generatedAt` set = generated; `failedAt` set = failed (see `failureReason`); `generatingAt` set without `generatedAt` = still generating; none set = pending. Surface any segment that isn't generated — segment-scoped reports for it will be empty or partial until generation finishes.

## Step 4: Deliverable

Markdown report:

1. **TL;DR** — 3 bullets: URL count, top issue category, health trend direction with delta.
2. **Crawl metadata** — project, crawl ID, start/finish times, total URLs, Core UI link.
3. **Top 5 issues** — table of report name, total URLs, category.
4. **Category snapshot** — table of category code, current score, contribution to issues.
5. **Health trend** — text sparkline or value-per-bucket table; flag any step changes.
6. **Recommended next steps** — 2–3 actions. Where useful, suggest invoking the `analyze-report-deep-dive` skill on a specific report or `analyze-url-investigation` on a problem URL.

Always include the `crawlId` and `coreUIUrl` so the user can re-run or open the dashboard. When linking to a specific report, use the `coreUIUrl` that `analyze_list_reports` returns on each row verbatim — never assemble report URLs from ids and codes yourself (the URL's report suffix is not just the template code).

## Common pitfalls

- **`reportCategoryCode: "all"` may return empty** — projects scoped to a single module (e.g. GEO-only) don't aggregate at `all`. Use a leaf code from `reportCategoriesSnapshot` instead.
- **Issue totals are per `reportType`** — default `Basic`. If the user is investigating a comparison crawl, also pull `Added` / `Removed` / `Missing` for context.
- **Segment generation is async** — don't draw conclusions from a segment-scoped report whose segment has no `generatedAt` yet (still generating, pending, or failed). Tell the user to retry once generation completes.

## Showing the crawl, its issues or the health trend

When the user asked to see a crawl at a glance, call `analyze_show_crawl` (`crawlId`, or `projectId` for the project's last finished crawl). In a host that supports MCP Apps it draws the overall health score, the URLs crawled, and the health score of each report category, and a category opens its own trend when tapped; elsewhere it returns the same figures as text.

When the user asked to see a site's issues, errors or problems, call `analyze_show_issues` (`crawlId` or `projectId`, optional `segmentId` and `reportCategoryCode`). It ranks the issue reports by report total times report weight, the order the Lumar app uses, with each report's total, its change since the previous crawl and a trend line; a report opens its rows when tapped. A total counts URLs for a report of pages and rows for a report of links or other items. For "what changed since the last crawl", pass `rank: "change"`: it ranks every report by how much it moved, good news and bad.

When the user asked to see or chart how health has moved, call `analyze_show_health` (`projectId`, optional `reportCategoryCode`, `segmentId`, `crawls`). In a host that supports MCP Apps it draws the latest score, the change since the previous crawl and the trend across recent crawls; elsewhere it returns the same figures as text. Do not repeat the view's numbers as a table; add what it cannot show, such as the reports behind a change.
