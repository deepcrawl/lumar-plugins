# Changelog

## 0.4.1 — 2026-11-30

- `analyze-export` names the host export links come from, `downloads.lumar.io`, which an assistant downloading files from a sandbox has to allow.
- `analyze-export` follows the export tools' new behaviour when the same export already exists: they return it with `reusedExistingExport: true` instead of an error.

## 0.4.0 — 2026-09-24

- Eight new skills: custom report management, project crawl settings, report scoring adjustments, crawl schedule history, segment previews, log and analytics source integrations, content relevance topic configuration, and AI sentiment by theme.
- Every existing skill brought up to date with the current Lumar MCP server, including theme sentiment, share-of-voice trends, crawl pause/resume/stop, and credit usage.
- The README now covers the Compact V2 tool surface (`lumar_find` / `lumar_read` / `lumar_act`), the Monitor toolsets, and the current tool list for each toolset.
