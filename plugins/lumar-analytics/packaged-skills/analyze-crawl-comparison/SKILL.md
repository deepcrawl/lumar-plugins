---
name: analyze-crawl-comparison
description: Explain why a Lumar Analyze crawl's results changed from an earlier crawl, starting from the settings each crawl actually ran with. Use when someone asks why URL counts, crawl depth or levels, issue totals or health scores moved between crawls, what settings a past crawl used, or whether anyone changed the crawl settings since the last crawl.
---

# Why did results change between crawls?

A crawl's results depend on its settings snapshot: a copy of the project's
crawl settings. Lumar records one when a crawl is created and another whenever
the limits or crawl rate are changed while it is queued or running. The tools
return the crawl's latest one. When two crawls disagree, rule a
settings change in or out first. It is one call, and it is the most common
cause.

Requires the `analyze:read` toolset.

## Step 0: Pick the two crawls

1. `analyze_list_projects` with `query` set to the project name or domain. If more than one project matches, ask which one.
2. `analyze_list_crawls` (`projectId`, `status: "finished"`, `limit: 5`). Default to the latest finished crawl and the one before it, unless the user named crawls. Both must belong to the same project.

## Step 1: Diff the settings

`analyze_compare_crawl_settings` (`crawlId`, `otherCrawlId`). The tool always
reports the older crawl as `before` and the newer one as `after`, whatever order
you pass the IDs in. Only settings that differ are listed:

- Scalars carry `before` and `after`, e.g. `limitLevelsMax: 10 → 5`.
- Lists carry `added` / `removed` entries and `beforeCount` / `afterCount`.
  `reordered: true` means the same entries in a different order, which matters
  for `urlRewriteRules` and `customExtractions`.
- `customRequestHeaders` and `rendererCookies` report only the header keys or
  cookie names that were added, removed or changed. Their values are never
  returned, so do not ask the user to paste them.
- `section` names the wizard section (`limits`, `scope-urls`, `spider-js`, …).
  Pass `sections` to narrow a long diff.

`changedCount: 0` means both crawls ran with identical settings. Then look
outside the settings: site changes, robots.txt or server errors, data-source
imports (GSC, GA4, logs, sitemaps), or a different module or report template
version. Crawl sources (`crawlTypes`) are recorded on the crawl, not in the
snapshot: compare them from `analyze_list_crawls`.

## Step 2: Connect each change to the symptom

| Symptom                                  | Settings to look at first                                                                                                                                                 |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Fewer or more URLs crawled               | `limitPagesMax`, `limitLevelsMax`, `startUrls`, `includeUrlPatterns` / `excludeUrlPatterns`, `urlSampling`, `dataOnlyCrawlTypes`, `includeSubdomains`, `secondaryDomains` |
| Depth or level distribution shifted      | `limitLevelsMax`, `startUrls`, link-following toggles in `scope-links`                                                                                                    |
| Rendered content, links or titles differ | `useRenderer`, `renderTimeout`, `rendererBlock*`, `userAgentCode`, `viewportWidth` / `viewportHeight`                                                                     |
| Pages newly blocked or allowed           | `useRobotsOverwrite`, `robotsOverwrite`, `ignoreXRobots`, `renderingRobotsCheckMode`                                                                                      |
| Issue counts moved with similar URLs     | the `thresholds` section (`maxTitleWidth`, `thinPageThreshold`, …) and `reportTemplateOverrides`                                                                          |
| Crawl stopped early                      | `failureRateLimitEnabled` / `failureRateThreshold`, `autoFinalizeOnCrawlLimits`, `maximumCrawlRate`                                                                       |

To see one crawl's full snapshot rather than a diff, use
`analyze_get_crawl_settings` (`crawlId`, optional `sections`). A snapshot is
what a crawl ran with. It is not the project's current settings: compare with
`analyze_get_project_settings` to see whether a change is still in place for the
next crawl.

## Step 3: Deliverable

1. **Answer first:** whether settings changed, and which change most plausibly explains the symptom.
2. **Changed settings:** a table of setting, before, after and section.
3. **Not explained by settings:** anything the diff does not account for, with the next check to make.
4. **Next step:** to revert a change, use the `analyze-project-settings` skill. It needs `analyze:admin`, and it applies from the next crawl.

## Pitfalls

- A crawl's snapshot is its latest one. If the limits or crawl rate changed
  mid-crawl, it shows the final values, not the ones the crawl started with,
  and there is no history of the change. Ask the user, or check whether the
  crawl's URL count stopped short of its start limit.
- In older crawls, a mid-crawl limit or rate change also copied `gaDateRange`,
  `minVisits` and `crawlRobotsTxtNoindex` onto the snapshot if they were edited
  during the crawl. The crawl never read them, so a difference in those three
  is not a reason results differ.
- A crawl that is still queued or running shows its own snapshot, not the
  project's current settings. Most edits made since it was created apply from
  the next crawl: `analyze_get_project_settings` shows them.
- Very old crawls may have no snapshot (`not_found/crawl_settings`). Compare
  two newer crawls instead.
- Some keys in a snapshot are not writable through `analyze_update_project`
  (`maxLinksProcessed`, `hasTestSitePassword`, `crawlOtherRel*`, `crawlSitemaps*`).
  Do not pass them back.
