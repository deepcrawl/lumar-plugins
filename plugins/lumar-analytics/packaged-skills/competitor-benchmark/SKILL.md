---
name: competitor-benchmark
description: Compare a brand against its competitors across visibility score, topic-by-topic performance, citation share, and brand mention quality. Use this skill whenever someone asks how their brand stacks up against competitors in AI search, wants a competitive AI Visibility analysis, asks "how do I compare to <competitor>?", "who's beating us in AI?", or wants to find topics where competitors dominate. Also trigger when users mention competitive analysis for GEO / AI search, brand share-of-voice in AI answers, or benchmarking against a specific competitor list.
---

# Competitor Benchmark

Compare a Lumar AI Visibility primary brand against tracked competitors. Highlights where the brand wins, where it loses, and which topics drive the gap.

## Tools

This skill uses **Lumar MCP tools** exclusively. All tool references below (`lumar_get_me`, `aivis_*`) refer to the Lumar connector (prefixed `lumar:` in the tool list).

## Parameters

- **brand_or_project**: What the user provides — brand name, project name, or "my project".
- **competitors**: Optional explicit list of competitor names/IDs. Defaults to all competitors tracked on the project.
- **timeframe**: Default `last_30d`. Accepts named windows or `{ start, end }`.

## Step 0: Resolve account, project, and brand set

1. `lumar_get_me` → pick AI-Visibility-entitled account (ask if multiple; system admins get no account list — resolve by name with `lumar_search_accounts`).
2. `aivis_list_projects` → pick project. Note its primary brand.
3. `aivis_list_brands` for the project with `types: ["Competitor"]` to get the tracked competitor list directly (types are `Own` / `Competitor` / `Other` / `Context`; omit the filter to see everything, including auto-discovered `Other` brands nobody has reviewed yet).
4. If the user named specific competitors, filter to those (use `query` for a name match; warn on any name that didn't match a tracked brand — suggest classifying it as `Competitor` via `aivis_update_brand`, or adding it on the project, before re-running).
5. If no list given, use the top 5 tracked competitors by visibility index from `aivis_get_top_brands`.

## Step 1: Leaderboard

`aivis_get_top_brands` (`projectId` + primary `brandId` as the focus brand) over `timeframe`. When the user named competitors, pass their raw IDs as `includeBrandIds` with `brandLimit` set to the number of rows wanted, so each one appears at its real rank even when it ranks low. Brands are ranked by `avgVisibilityIndex`; each also carries `avgPresenceRate`, `avgQualityScore` and `promptRunCount`, the runs its presence rate and visibility index are counted over (runs since it first appeared in an AI answer, or every run for an `Own` brand). Build a single table:

| Rank | Brand | Visibility index | Presence rate | Quality score | Runs | Δ vs prior period |

Flag a competitor whose `promptRunCount` is far below the primary brand's: it was first seen recently, so its rates rest on few runs and can swing from one period to the next.

For the Δ column, the tool has no comparison parameter — call it a second time with the equivalent prior window and diff the two result sets.

Mark the primary brand row (⭐). The tool returns ~8 brands and always includes the focus brand, so the primary is guaranteed to appear.

## Step 2: Per-topic head-to-head

For each topic returned by `aivis_list_topics` (primary brand), pull the same metric for each competitor:

1. Call `aivis_list_topics` once per competitor brand ID. (Topics are project-scoped, so the topic IDs are stable across brands — you're just changing the lens.)
2. Build a matrix:

   - Rows: topics (project-wide)
   - Columns: primary brand + each competitor
   - Cells: visibility index (`avgVisibilityIndex`)

3. Shortlisting a large project: matrixing every topic is expensive, so narrow the row set first with one call — `aivis_list_topics` with `sortBy: "mentionShareOfVoice", sortDirection: "ASC"` and `brandTypes: ["Own", "Competitor"]`. Then matrix only the shortlisted topics through step 1.

   Each row also carries `presenceRateLeader`, the topic's leading brand by Presence Rate with its own `gap` in percentage points. It measures reach (in how many of its runs a brand was mentioned or cited) rather than share, and unlike `mentionShareOfVoiceLeader` a brand that was only cited can lead it, so the two leaders can differ on the same topic.

   This sorts on the primary brand's own share, **not** on the `gap` each row carries, so the order alone is not a priority list: a topic where the primary holds 10% against a 10% leader (gap 0) sorts ahead of one where it holds 20% against an 80% leader (gap −60). Take a generous slice — several pages — and rank it yourself by the most negative `gap`. Topics with no measurement in the window sort last in either direction.

4. Surface:
   - **Topics where the primary wins** (highest index in row) — at least 3 examples.
   - **Topics where a competitor wins by ≥ 10 points** — at least 3 examples. These are the priority gaps.
   - **Topics where no brand is doing well** (all < 20) — "open territory" the primary can claim with more prompts/content.

## Step 3: Citation vs mention asymmetry

For the primary brand and the top 2 competitors, call `aivis_get_brand_signals` with `type: "both"`. Compare:

- Citation count and average citation quality.
- Mention reach and average mention quality. Compare `answerCount` (distinct answers naming the brand): it is the fair head-to-head measure, since `totalCount` counts every mention and a brand named repeatedly in one answer inflates it. Keep `totalCount` as a volume figure.

Two common patterns to call out:

- **Citation-rich, mention-poor**: brand has authoritative pages but isn't being talked about by name. Implies a brand-recognition or category-positioning problem.
- **Mention-rich, citation-poor**: brand has buzz but no content AI providers trust as sources. Implies a content/SEO problem.

To see which pages feed a competitor's mentions, call `aivis_get_brand_signals` with `type: "mentions"`, the competitor's `brandId`, `answerMentionsOwnBrand: false` and `citationSource: "ThirdPartyDomain"`. That returns answers naming the competitor but not the primary brand, sourced from pages neither brand owns. Group the returned `citations[].domain` to find the independent sources worth pursuing. An empty `citations` list means the AI platform did not report its sources for that passage, not that the mention was unsourced.

To see whose pages AI providers cite on a contested topic or prompt, call `aivis_get_brand_signals` with `type: "citations"`, no `brandId`, and the `topicId` or `promptId`. Each row is a cited page with the `brand` that publishes it (null when no brand was recognised), so one call ranks the primary brand's pages against competitors' and independent sources. Pass `brandTypes: ["Own", "Competitor"]` to keep only the two sides of the comparison. Always scope it to a topic or prompt: across a whole project the list covers every cited page.

## Step 4: Prompt-level wins and losses (optional, gated by depth)

If the user asked for a "deep" or "detailed" benchmark — or if Step 2 surfaced a topic gap they want to drill into — pick the 1–2 most lopsided topics and:

1. `aivis_list_prompts` filtered by that topic.
2. For the worst-performing prompt for the primary brand on that topic, call `aivis_get_prompt_run_details` on a recent run (pass `verbose: true` for the full answer text — the default is a 500-char preview) to surface the actual AI answer, which brands were cited/mentioned, and which sources beat the primary brand.

Don't do this for every topic — keep it to 1–2 illustrative drill-downs so the report stays scannable.

## Showing the ranking

When the user asked to see or show how the brand compares rather than to have it analysed, call `aivis_show_competitors` (`projectId`, optional `brandId`, `timeframe`, `brands`) first. In a host that supports MCP Apps it draws the brand's rank, share of voice by brand and each brand's headline figures, and a competitor opens its own trend when tapped; elsewhere it returns the same figures as text. Do not repeat the view's numbers as a table. Continue with the steps above only for what the view cannot show, such as the topic matrix.

## Step 5: Deliverable

Write the benchmark as a markdown report with:

1. **TL;DR** — 3 bullets: where the primary brand stands, biggest competitor threat, most actionable gap.
2. **Leaderboard table** — top brands with deltas.
3. **Topic matrix** — wins / losses / open territory.
4. **Citation vs mention pattern** — which side of the asymmetry each brand sits on.
5. **Recommended actions** — 3–5 specific moves. For each, suggest which skill to run next (e.g. the `prompt-investigation` skill on a prompt id).

## Common pitfalls

- **Comparing brands across projects**: AI Visibility brands belong to a project. If a competitor is tracked under a different project, you can't compare them directly — point that out instead of returning a misleading table.
- **Tiny sample sizes**: in short windows, a competitor with 1 winning run on a topic can look like a "leader" when it's noise. First skip topics with `totalRuns < 5` altogether. On the rest, read each topic leader's `promptRunCount`, the topic runs it is tracked for, and treat a leader with fewer than 5 as unproven. Brands carry the same `promptRunCount` in the leaderboard, and `aivis_list_brands` can filter on it (e.g. `promptRunCount: { ge: 20 }`) to leave out brands first seen too recently to compare.
- **Domain attribution**: a brand only gets credit for citations to domains attached to it. If the user is surprised a competitor's citations are low, check whether their domains are fully attached via `aivis_list_brand_domains`.
