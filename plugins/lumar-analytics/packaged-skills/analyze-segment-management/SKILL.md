---
name: analyze-segment-management
description: Create, update, or delete Lumar Analyze segments from structured URL filter rules. Use this skill whenever someone asks to "create a segment", "save these URLs as a segment", "segment pages where status is 404", "update the segment filter", "rename this segment", or "delete a segment". Also trigger when users want report rows, health trends, or future crawls scoped to a reusable URL subset.
---

# Analyze Segment Management

Create and maintain Analyze segments: reusable URL subsets that slice reports and health trends. Segments are defined by CrawlUrl metric filter rules. A new segment is generated for the project's recent finished crawls (unless back-generation is skipped) and for every crawl that starts after it exists. A crawl that is already crawling keeps the segments, and filters, it started with.

## Parameters

- **project**: Analyze project name/domain. Required unless the user provides a segment ID and only wants deletion.
- **segment**: Segment name or ID for update/delete.
- **criteria**: Natural-language URL rules, report filters, explicit `filterRules`, or a raw nested `filter`.
- **operation**: `preview`, `create`, `update`, `delete`, `list`, or `inspect`. Infer from the request.
- **run_crawl_after**: Optional. Only run a crawl after create/update if the user asks or needs fresh segment data immediately.

## Step 0: Resolve project and current segments

1. `lumar_get_me` → pick an Analyze-entitled account. System admins get no account list — resolve the account by name with `lumar_search_accounts` instead.
2. `analyze_list_projects` with `query` if the project is named.
3. `analyze_list_segments` with `projectId` to find existing segments or check for name collisions.

Ask when multiple projects or segments match. Never silently update or delete a segment from an ambiguous name.

## Step 1: Build filter rules

For preview or create/update with criteria:

1. Get a recent finished crawl from the project's `lastFinishedCrawl.id` in `analyze_list_projects` (call `analyze_list_crawls` with `status: "finished"`, `limit: 1` only when the project was not listed).
2. Call `analyze_get_report_metadata` with `crawlId` and `reportTemplateCode: "all_pages"` to discover valid CrawlUrl metric codes and allowed predicates.
3. Translate the user criteria into `filterRules` and `filterOperator`, or — when the logic mixes AND/OR/NOT in ways a flat list cannot express — a raw nested `filter`.
4. If a metric or predicate is uncertain, show the likely interpretation and ask before writing.

Two filter inputs, mutually exclusive — pass exactly one:

- **`filterRules` + `filterOperator`** (preferred shorthand): same shape as `analyze_list_report_rows`. Rules are capped at 20. Use `filterOperator: "or"` only when the user asked for OR semantics; default is AND. The server writes the segment in the nested UI-compatible format (an outer OR of AND groups) automatically. Custom metrics are referenced with the dotted `customMetrics.<code>` form in `metricCode`; an object array's member takes one more segment (`customMetrics.<code>.<member>`, or plain `<code>.<member>` for a standard object-array metric such as `schemaIssuesCountByType.schemaType`).
- **`filter`** (raw nested escape hatch): the exact `_and` / `_or` / `_not` ConnectionFilter JSON the API and dashboard use, sent verbatim. Metric leaves are `{ "<metricCode>": { "<predicate>": value } }`; custom metrics and object-array members must be genuinely nested (`{ "customMetrics": { "<code>": { ... } } }`, `{ "schemaIssuesCountByType": { "schemaType": { ... } } }`), never dotted keys. To keep the segment editable in the dashboard filter UI, stay with the OR-of-ANDs shape: `{ "_or": [ { "_and": [ ... ] } ] }` (deeper nesting and `_not` crawl correctly but render read-only).

When editing an existing segment, read its `filter` field from `analyze_list_segments` (the canonical nested JSON that round-trips), change what you need, and pass the result straight back to `analyze_update_segment` as `filter` — no conversion. Prefer `filter` over the raw stored `crawlUrlFilter`, which may be in a legacy flat shape.

## Step 2: Preview the filter

For filters containing at most 20 predicates, call `analyze_preview_segment` with the finished `crawlId` from the target project and exactly the filter inputs you intend to save. It requires only `analyze:read` and returns `matchingUrlCount` without saving a segment or starting a crawl. Segment writes can accept larger raw filters, but those cannot be previewed in one call; explain that limit and continue with the authorized write when the definition is otherwise ready.

Accessibility and SiteSpeed previews enforce the same limited segment grammar as writes: URL, discovery-source, custom-extraction, and custom-metric fields joined with AND/OR groups. They reject `_not` and other Crawl URL metrics.

Show the count and crawl used. If the count is zero or unexpectedly broad, check the criteria and metric codes, adjust the filter, and preview again. An unavailable-data error is not a zero match count: choose another finished, unarchived crawl when available. If none is available, report that the preview cannot be completed.

For a preview-only request, stop with the proposed filter and count. For an authorized create/update, save the same previewed filter. Preview counts apply to the selected crawl; they do not guarantee future counts or validate write permissions and segment quotas. Skip preview for changes to name/group only or deletion.

## Step 3: Write

- Create: `analyze_create_segment` with `projectId`, `name`, optional `group`, and the filter (`filterRules` + optional `filterOperator`, or raw `filter`). A filter is required.
- Update: `analyze_update_segment` with `segmentId` plus only changed fields. When `filterRules` or `filter` is passed it fully replaces the existing filter — there is no partial merge.
- Delete: confirm first, then `analyze_delete_segment`. Deletion removes the segment definition and generated per-crawl segment data, including from a crawl that is still running, and unscopes tasks attached to that segment.

## Step 4: Aftercare

Changed segment filters do not backfill historic crawls. A crawl that has started but is not finished keeps the segments and filters it started with, so a create or filter edit made during a crawl first shows up in the next crawl to start; a delete takes effect at once, even on an unfinished crawl. If they asked for immediate data, first check whether a crawl is running: if one is, tell the user the change applies once it finishes and the next crawl runs, because `analyze_run_crawl` fails while a crawl is running. A new segment usually needs no crawl, since it is back-generated for recent finished crawls. Otherwise, call `analyze_run_crawl` after the segment write and return the queued crawl ID/dashboard URL.

For verification, use `analyze_list_segments` again. For crawl-level generation status after a crawl starts or finishes, call `analyze_list_segments` with `crawlId`.

## Deliverable

Include:

1. Segment name and ID, if saved.
2. Filter rules in plain English.
3. Preview match count and crawl used, or why preview was unavailable; for saved segments, whether data is available now or waits for the next crawl.
4. Any crawl you queued.

## Common pitfalls

- **Metadata first** — do not invent metric codes or predicates. Use `analyze_get_report_metadata` on `all_pages`. Custom metric codes are not in that catalog — discover them via the project's SPR context or custom-metric tools.
- **One filter input** — `filterRules` and `filter` are mutually exclusive; passing both is a validation error.
- **Updates replace filters** — preserve the old filter unless the user asked to change it.
- **Legacy "Unsupported segment format"** — segments saved in an old flat shape show as uneditable in the dashboard; re-saving the segment through `analyze_update_segment` rewrites it in the nested format and restores editability.
- **No historic backfill** — new definitions apply to future crawls.
- **Delete is destructive** — confirm before calling `analyze_delete_segment`.
