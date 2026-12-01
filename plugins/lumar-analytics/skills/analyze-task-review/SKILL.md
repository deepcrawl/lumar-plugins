---
name: analyze-task-review
description: Review and maintain Lumar Analyze remediation tasks — list active tasks across an account or project, prioritise by deadline and severity, update task fields, and close completed work. Use this skill whenever someone asks "what tasks do I have open?", "show me the SEO backlog", "what's assigned to <person>?", "any tasks due this week?", "mark this done", "reassign this task", or wants to clean up the task list.
---

# Analyze Task Review

Surface Analyze remediation tasks (project- or account-scoped), prioritise them, and call out anything overdue, deadline-imminent, or unassigned. Also handles direct maintenance requests such as changing priority, assignees, deadlines, status, and closing tasks.

## Parameters

- **scope**: `project` or `account`. Default `account` when the user asks "what's on my plate" without naming a project.
- **project_or_account**: Project name/domain when `scope=project`. Account name when `scope=account` (auto-pick if single).
- **status**: Optional `Backlog`, `ToDo`, `InProgress`, `Testing`, `Done`. Default: all active.
- **priority**: Optional `Critical`, `High`, `Medium`, `Low`, `Note`.
- **assignee**: Optional email or name to filter by.
- **active_only**: Default `true` (excludes tasks with `fixedAt` set). Set `false` only when the user explicitly wants the full history.
- **mutation**: Optional task update request (status, priority, assignees, deadline, fixed date, description/how-to-fix, delete).

## Step 0: Resolve scope

1. `lumar_get_me` → Analyze-entitled account (auto-pick if single, ask if multiple). System admins get no account list — resolve the account by name with `lumar_search_accounts`.
2. If `scope=project`, `analyze_list_projects` with `query` to resolve `projectId`.

## Step 1: Fetch tasks

`analyze_list_tasks` with:

- Either `projectId` (project scope) or `accountId` (account scope; omit to auto-resolve).
- `activeOnly`, `status`, `priority`, `query` (substring on title), `segmentId` as supplied.
- `limit: 100` to minimise pagination on review-style use.

If `pagination.has_next_page`, mention the cap and offer to page further (passing `pagination.next_cursor` as `cursor`) only if the user asks.

## Step 2: Prioritise client-side

Sort and bucket the returned tasks:

- **Overdue** — `deadlineAt < now` and `status != "Done"`.
- **Due this week** — `deadlineAt` within next 7 days.
- **High signal, no deadline** — `priority` in (`Critical`, `High`) with no `deadlineAt`. Flag for assignment.
- **Stale** — `status: "InProgress"` with `updatedAt` > 14 days ago. Suggest a status check. (Results come back newest-updated first.)
- **Unassigned** — `assignedTo` empty.

Apply assignee filter (if given) before bucketing — `assignedTo` is a plain list of email addresses; match against it.

## Step 3: Surface report context

Each task carries `reportTemplate.code` + the saved `filters`. Where useful, name the report in plain English (e.g. "duplicate_pages → Duplicate pages report on crawl <id>") so the user remembers what each task is about. If `identified` is set, include the count. For a URL-based task whose `urlSnapshot.truncated` is true, also say how many of those URLs it tracks (`urlSnapshot.urlLimit`) so the count does not read as full coverage; while `urlSnapshot.status` is `Pending`, say it will track that many.

## Step 4: Optional task maintenance

For direct update requests, resolve the task ID first:

1. If the user supplied a task ID, call `analyze_get_task`.
2. Otherwise call `analyze_list_tasks` with `query` or the current filtered list and ask if more than one task plausibly matches.
3. Use `analyze_update_task` for field edits. Only pass fields the user asked to change.

Common updates:

- Close/fix: `analyze_update_task` with `status: "Done"` and/or `fixedAt` set to the resolution timestamp. Use the current timestamp only when the user says it is fixed now.
- Reopen: `analyze_update_task` with `fixedAt: null` and the requested active status.
- Reassign: pass the full replacement `assignedTo` email list. An empty array or `null` clears assignees.
- Clear nullable fields: pass `null` for `deadlineAt`, `fixedAt`, `description`, `howToFix`, `status`, `position`, or `assignedTo`.
- Notify assignees only when the user asks; default `notifyAssignees: false`.

Use `analyze_delete_task` only when the user explicitly asks to delete and confirms after you explain it permanently deletes the task and external links. Prefer closing via `analyze_update_task`.

## Step 5: Deliverable

Markdown:

1. **TL;DR** — total active tasks, overdue count, due-this-week count.
2. **Overdue** table — title, priority, deadline, days late, assignees, report.
3. **Due this week** table — same columns.
4. **High-priority unscheduled** — items needing deadlines/assignees.
5. **Recommended next steps** — 2–3 specific moves. If you changed tasks, include a short "Changes made" list with task IDs and updated fields.

## Common pitfalls

- **Updates replace lists** — `assignedTo` is a full replacement list, not a patch. Preserve existing assignees unless the user asked to replace or clear them.
- **Delete is destructive** — prefer `status: Done` / `fixedAt` unless the user clearly wants deletion.
- **`activeOnly=true` by default** — completed tasks (`fixedAt` set) are excluded. Switch off only when the user wants history.
- **Account-scope is broad** — multi-project accounts can have hundreds of tasks. `priority` accepts a single value, not a list — filter to `priority: "Critical"` (or fetch broadly and bucket client-side) unless the user explicitly wants everything.
- **`segmentId` filter** only matters for projects with segments enabled; passing it to a project without segments narrows results to nothing.
