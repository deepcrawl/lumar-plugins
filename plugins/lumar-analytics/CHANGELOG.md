# Changelog

## 0.6.2 — 2026-12-17

- The skills now match Lumar MCP server 1.26.0. Six were updated.
- `competitor-benchmark` and `ai-visibility-audit`: brand tables show how many runs each brand's figures rest on, so a competitor first seen recently is flagged instead of read as a leader. Topics name their leading brand by Presence Rate, and topics a competitor leads are reported as contested.
- `prompt-investigation`: explains how an answer was scored. Where an answer is scored per brand, it reports each brand's score for the whole answer with its six components, and lists mentions the answer left unscored.
- `analyze-run-crawl`: says why a paused crawl paused, for example because a credit pool ran out.
- `analyze-report-deep-dive`: when a page of report rows is too large to return, it halves the page size and carries on.
- `analyze-custom-metrics`: a custom report's Added, Removed and Missing views skip its saved filter, in the rows and in the CSV export alike.

## 0.6.1 — 2026-12-14

- The skills now match Lumar MCP server 1.25.0. Four were updated.
- `analyze-project-settings` and `analyze-source-integrations`: credentials are entered in the Lumar app, never through an assistant. That covers test-site passwords, custom request header and cookie values, API callback header values, Web Bot Auth signatures, Logz.io tokens and Splunk passwords. If you paste one into a conversation, the assistant does not use it.
- `analyze-project-settings`: project settings now say which changes a running crawl refuses, which it picks up and which wait for the next crawl. Majestic settings can be changed while a crawl runs.
- `prompt-investigation`: start from a page to find every prompt and answer that cites it, under any spelling of its URL, and read every sentiment claim an answer made about your brand.
- `account-member-admin`: API callback header values are set in the Lumar app.

## 0.6.0 — 2026-12-03

- In Claude Code the plugin now only connects the Lumar MCP server. The skills come from the server itself, which sends the ones your connection's toolsets can run and keeps them current with each server release. They are listed under the Lumar server's name, no longer as `lumar-analytics:<skill>`.
- This needs Claude Code 2.1.331 or later with skills from MCP servers turned on. Where it is off, Claude reads the same skills as MCP resources when the server points it to one.
- Cursor and Codex are unchanged: they keep loading the skills packaged with the plugin.
- New skill: `account-member-admin` lets account Admins invite, remove and change the role of members, and change account-wide settings such as country, time zone, API callback and crawl proxy.
- The skills now match Lumar MCP server 1.24.0. Updates since 1.23.0 cover seven skills: batching up to 10 category health trends or stored HTML pages in one call, crawl settings staying locked to the crawl from creation, account credentials and SSO invites requiring the Admin role, and per-theme brand sentiment capture being on by default.
- Previous 1.23.0 skill updates: crawl reports are reached straight from the project list, issue reports are ranked as the Lumar app ranks them, whole reports go to the CSV export instead of being paged, URL lookups tolerate small differences in how a URL is written, custom metric tests fail when the container fails on a test page, containers can be renamed and their defaults changed, Majestic backlink settings can be edited, discovered brand domains can be claimed, and page evaluations explain a broken Web Bot Auth signature.

## 0.5.0 — 2026-12-01

- New skill: `analyze-crawl-comparison` explains why results changed between two crawls, starting from the settings each crawl actually ran with.
- The skills now match Lumar MCP server 1.22.0. Eighteen were updated, covering the interactive views (`analyze_show_*`, `aivis_show_competitors`), analytics CSV uploads including AI referral sources, independent sources behind brand mentions, positive / neutral / negative claim counts for sentiment themes, project setup progress, the `Context` brand type, custom metric keys, how segments are generated for recent crawls, and the settings a running crawl accepts.
- Claude Code installs in one step: `/plugin install lumar-analytics --marketplace deepcrawl/lumar-plugins`.
- The README links to the Lumar API documentation for authentication, toolsets, and tool surfaces. It no longer carries its own copy of the tool list.

## 0.4.1 — 2026-11-30

- `analyze-export` names the host export links come from, `downloads.lumar.io`, which an assistant downloading files from a sandbox has to allow.
- `analyze-export` follows the export tools' new behaviour when the same export already exists: they return it with `reusedExistingExport: true` instead of an error.

## 0.4.0 — 2026-09-24

- Eight new skills: custom report management, project crawl settings, report scoring adjustments, crawl schedule history, segment previews, log and analytics source integrations, content relevance topic configuration, and AI sentiment by theme.
- Every existing skill brought up to date with the current Lumar MCP server, including theme sentiment, share-of-voice trends, crawl pause/resume/stop, and credit usage.
- The README now covers the Compact V2 tool surface (`lumar_find` / `lumar_read` / `lumar_act`), the Monitor toolsets, and the current tool list for each toolset.
