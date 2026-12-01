---
name: visibility-trend
description: Analyse how a brand's AI Visibility score has changed over time, attribute movement to specific topics or prompts, and detect step changes. Use this skill whenever someone asks "why did our visibility drop?", "what changed in our AI Visibility?", wants to see a visibility trend chart, asks for a week-over-week or month-over-month comparison, or needs to investigate a sudden score change. Also trigger when users mention visibility drift, attribution, or want to understand which topics moved the overall score.
---

# Visibility Trend Analysis

Trace a Lumar AI Visibility score over time, attribute changes to the topics and prompts that moved, and flag step changes worth investigating.

## Tools

This skill uses **Lumar MCP tools** exclusively. All tool references below (`lumar_get_me`, `aivis_*`) refer to the Lumar connector (prefixed `lumar:` in the tool list).

## Parameters

- **brand_or_project**: Brand name, project name, or "my project".
- **timeframe**: Default `last_90d` so trend is visible. Accepts named windows or `{ start, end }`.
- **granularity**: How to bucket the series — `Day`, `Week`, or `Month` (the tool's `granularity` enum; default `Day`). Prefer `Week` for `last_90d`+, `Day` for shorter windows.

## Step 0: Resolve account, project, and brand

1. `lumar_get_me` → pick AI-Visibility-entitled account. (System admins get no account list — resolve by name with `lumar_search_accounts`.)
2. `aivis_list_projects` → pick project. Note the primary brand.

## Step 1: Pull the score time series

`aivis_get_visibility_scores` for the primary brand over `timeframe`, with the requested `granularity`, passing `comparisonTimeframe` set to an equal-length prior window so each trend returns a `previousPeriod` for delta calculation.

Each datapoint carries three headline metrics: `avgPresenceRate` (% of the brand's tracked runs it appeared in, 0–100: runs since it first appeared in an AI answer, or every run for an `Own` brand), `avgQualityScore` (75 % mention quality + 25 % citation quality), and `avgVisibilityIndex` (the composite ranking blend; `avgVisibilityScore` is its deprecated alias). Track the visibility index as the headline trend line.

Render a compact text-mode chart (sparkline characters or a simple table — markdown can't draw real charts). Annotate:

- Current vs prior-period index and delta.
- Max and min points in the window with their dates.
- Any single-bucket move ≥ 5 points (up or down) — these are step changes worth investigating.

## Step 2: Decompose the score

The visibility index blends two sides — citation quality (25%) and mention quality (75%), each scaled by how often the brand appears. The response doesn't expose the per-side appearance rates, so don't try to reconstruct the exact components; diagnose from what it does return: `avgCitationQualityScore` and `avgBrandMentionQualityScore` for the quality sides, `totalBrandCitations` and `totalBrandMentions` for the volume sides, and check `avgPresenceRate` separately — a presence-rate drop with stable quality means the brand appears less often; stable presence with falling quality means the appearances got weaker. If both components move together, the change is broad-based. If only one moved, the diagnosis narrows:

- **Mentions component dropped, citations stable**: AI answers stopped talking about the brand by name. Often follows a category shift, a competitor PR moment, or a brand positioning change.
- **Citations component dropped, mentions stable**: AI providers stopped citing the brand's pages as sources. Often follows a sitemap / robots / canonical change, a site migration, or content being deindexed.
- **Both dropped uniformly**: usually a coverage issue — fewer prompt runs completed in the window. Check `totalRuns` per bucket; if it dropped, runs were paused or failed, not visibility itself.

## Step 3: Attribute movement to topics

For the period showing the biggest delta:

1. Call `aivis_get_visibility_scores` once with `groupByTopic: true` and a `comparisonTimeframe` covering the prior period — it returns per-topic trends each with a `previousPeriod`, so one call replaces per-topic fan-out.
2. Compute per-topic delta from `previousPeriod`. Sort.
3. Surface:
   - **Top 3 topics that gained score**.
   - **Top 3 topics that lost score**.
   - Whether the overall change is concentrated in 1–2 topics or spread across many.

If concentrated (one topic explains > 50 % of the move), recommend the user drill into that topic with the `prompt-investigation` skill on its worst-moving prompt.

## Step 4: Step-change investigation

If Step 1 flagged a step change (≥ 5 point move in a single bucket):

1. Note the bucket boundary date.
2. `aivis_list_prompt_provider_visibility` (`projectId` + primary `brandId`) twice — once with `timeframe` set to the step bucket, once to the equivalent prior window. Compare the provider mix and `totalRuns` per provider — did a provider start or stop? Did run volume jump? (`aivis_list_prompt_runs` can't do this at project scope — it requires a specific `promptId` + `brandId`.)
3. Check whether the project added or removed topics/prompts around that date. (`aivis_list_topics` and `aivis_list_prompts` don't return creation dates directly, but the user usually knows.)
4. For GEO-app projects, `aivis_list_discovered_pages` with `timeframe` = the step bucket and `comparisonTimeframe` = the prior window shows which pages entered or left AI answers (`previousPeriod` deltas per URL) — a competitor page suddenly ranking often explains a mention-side drop.
5. If none of those explain it, the answer is in the prompt-run details — pick one prompt that scored very differently in the step bucket vs neighbouring buckets (drill in with `aivis_list_prompt_runs` on that `promptId` + `brandId`) and recommend the `prompt-investigation` skill on it.

## Step 5: Deliverable

Markdown report:

1. **TL;DR** — current score, delta, biggest mover.
2. **Trend chart** — text/markdown table or sparkline.
3. **Component breakdown** — citations vs mentions over time.
4. **Topic attribution** — winners and losers.
5. **Step changes** — annotated bucket boundaries with hypothesised cause.
6. **Recommended next steps** — 2–3 follow-ups, each tied to a specific observation.

## Common pitfalls

- **Short window noise**: `last_7d` trends are usually noise unless run volume is very high. Default to `last_90d` with weekly granularity for trend questions; only zoom to daily when investigating a confirmed step change.
- **Comparing visibility scores across brands**: the score is brand-relative. The same topic can produce a 60 for one brand and 20 for another simply because they're being measured differently — never present cross-brand deltas without `aivis_get_top_brands` context.
- **Confusing run-volume changes with visibility changes**: if run volume per bucket varies, the √(appearance-rate) dampener in the visibility index can swing scores even when raw quality scores are flat. Always plot run volume (and `avgPresenceRate`) alongside the index.
- **Deprecated score field**: `avgVisibilityScore` is an alias of `avgVisibilityIndex` — treat them as one metric, never chart both.

## Showing the trend

When the user asked to see or chart the trend rather than to have it analysed, call `aivis_show_visibility` (`projectId`, optional `brandId`, `timeframe`, `granularity`) first. In a host that supports MCP Apps it draws the visibility index against the previous period with share of voice beside competitors; elsewhere it returns the same figures as text. Do not repeat the view's numbers as a table. Continue with the steps above only for the analysis the view cannot show, such as per-topic movers.
